//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Observation

/// A chat in the Select list: the upstream room with what Select changed locally.
struct SelectChatListRow: Identifiable, Equatable {
    let room: HomeScreenRoom
    let isPinned: Bool
    let isMuted: Bool
    /// `nil` for a direct chat and for a group the catalogue doesn't have.
    let groupType: SelectChatGroupType?
    
    var id: String {
        room.id
    }
}

/// The Select part of the chat list: pinned chats first, «Скрыть» locally, pin and mute shown before the server
/// confirms them (the upstream list catches up through the room list), and the groups of one city.
@Observable
final class SelectChatListModel {
    typealias Sections = (pinned: [SelectChatListRow], others: [SelectChatListRow])
    
    /// Everything the sections depend on.
    private struct SectionsInput: Equatable {
        let rooms: [HomeScreenRoom]
        let isSearching: Bool
        let cityID: String?
        let groups: [String: SelectGroupSummary]
        let hiddenRooms: [String: String]
        let pinnedOverrides: [String: Bool]
        let mutedOverrides: [String: Bool]
    }
    
    /// The `UserDefaults` suite of the chat list, cleared by the UI test root before each scenario.
    static let suiteName = "io.select.chats"
    
    private let userDefaults: UserDefaults
    private let hiddenRoomsKey: String
    private let notificationSettings: NotificationSettingsProxyProtocol?
    
    /// Hidden chats and what their last message was when hidden: a new message brings a chat back.
    private(set) var hiddenRooms: [String: String]
    /// What a swipe changed and the room list doesn't show yet.
    private(set) var pinnedOverrides: [String: Bool] = [:]
    private var mutedOverrides: [String: Bool] = [:]
    /// The bells the server took and the room list doesn't show yet: where a failed change goes back to.
    @ObservationIgnored private var savedMutes: [String: Bool] = [:]
    @ObservationIgnored private var pinTimeoutTasks: [String: Task<Void, Never>] = [:]
    private let pinTimeout: Duration
    /// The last sections: the screen asks for them at every update, the keyboard and the focus included.
    @ObservationIgnored private var lastSections: (input: SectionsInput, sections: Sections)?
    
    @ObservationIgnored private var hasLoadedGroups = false
    @ObservationIgnored private var isLoadingGroups = false
    /// The new groups that came while the catalogue was loading.
    @ObservationIgnored private var waitingRoomIDs: Set<String> = []
    /// The groups the catalogue was already asked for.
    @ObservationIgnored private var requestedRoomIDs: Set<String> = []
    
    init(userID: String,
         userDefaults: UserDefaults = UserDefaults(suiteName: SelectChatListModel.suiteName) ?? .standard,
         notificationSettings: NotificationSettingsProxyProtocol?,
         pinTimeout: Duration = .seconds(30)) {
        self.userDefaults = userDefaults
        self.pinTimeout = pinTimeout
        hiddenRoomsKey = "select.hiddenRooms.\(userID)"
        self.notificationSettings = notificationSettings
        hiddenRooms = userDefaults.dictionary(forKey: hiddenRoomsKey) as? [String: String] ?? [:]
    }
    
    /// The visible chats, pinned ones first. A search shows every match in one list, hidden chats and other cities included.
    ///
    /// `cityID` leaves the groups of one city, by `groups`. Direct chats are in every city, and so is a group whose city
    /// isn't known: its messages must not disappear.
    func sections(of rooms: [HomeScreenRoom],
                  isSearching: Bool = false,
                  cityID: String? = nil,
                  groups: [String: SelectGroupSummary] = [:]) -> Sections {
        let input = SectionsInput(rooms: rooms, isSearching: isSearching, cityID: cityID, groups: groups,
                                  hiddenRooms: hiddenRooms, pinnedOverrides: pinnedOverrides, mutedOverrides: mutedOverrides)
        if let lastSections, lastSections.input == input {
            return lastSections.sections
        }
        let sections = makeSections(input)
        lastSections = (input, sections)
        return sections
    }
    
    private func makeSections(_ input: SectionsInput) -> Sections {
        let rows = input.rooms
            .filter { room in input.isSearching || (!isHidden(room) && Self.isRoom(room, in: input.cityID, groups: input.groups)) }
            .map { room in
                SelectChatListRow(room: room,
                                  isPinned: pinnedOverrides[room.id] ?? room.isFavourite,
                                  isMuted: mutedOverrides[room.id] ?? room.badges.isMuteShown,
                                  groupType: room.isDirect ? nil : input.groups[room.id].map { $0.kind == .open ? .open : .closed })
            }
        guard !input.isSearching else { return ([], rows) }
        return (rows.filter(\.isPinned), rows.filter { !$0.isPinned })
    }
    
    /// Fills the runtime's known groups from the catalogue: when the chats open, until it succeeds, then once for every
    /// new group among `rooms` that isn't known.
    func loadGroups(for rooms: [HomeScreenRoom], runtime: SelectRuntime, isAppearing: Bool = false) async {
        guard let session = runtime.sessionContext else { return }
        let newRoomIDs = Set(rooms.filter { $0.type != .placeholder && !$0.isDirect && runtime.knownGroups[$0.id] == nil }.map(\.id))
            .subtracting(requestedRoomIDs)
        guard !newRoomIDs.isEmpty || (isAppearing && !hasLoadedGroups) else { return }
        waitingRoomIDs.formUnion(newRoomIDs)
        guard !isLoadingGroups else { return }
        
        isLoadingGroups = true
        defer { isLoadingGroups = false }
        repeat {
            requestedRoomIDs.formUnion(waitingRoomIDs)
            waitingRoomIDs = []
            hasLoadedGroups = await loadCatalogue(session: session, runtime: runtime)
            waitingRoomIDs = waitingRoomIDs.filter { runtime.knownGroups[$0] == nil }
        } while !waitingRoomIDs.isEmpty
    }
    
    /// Pinning is the upstream favourite: the caller sends `.markRoomAsFavourite`.
    ///
    /// Upstream only logs a failure, so a pin the room list doesn't confirm within `pinTimeout` goes back.
    func setPinned(_ isPinned: Bool, roomID: String) {
        pinnedOverrides[roomID] = isPinned
        pinTimeoutTasks[roomID]?.cancel()
        pinTimeoutTasks[roomID] = Task { [weak self, pinTimeout] in
            try? await Task.sleep(for: pinTimeout)
            guard !Task.isCancelled else { return }
            self?.dropPinnedOverride(roomID: roomID)
        }
    }
    
    /// Forgets the local pins and bells the room list has caught up with, so later changes made elsewhere show.
    func dropConfirmedOverrides(for rooms: [HomeScreenRoom]) {
        for room in rooms {
            if pinnedOverrides[room.id] == room.isFavourite {
                dropPinnedOverride(roomID: room.id)
            }
            if mutedOverrides[room.id] == room.badges.isMuteShown {
                mutedOverrides[room.id] = nil
            }
            if savedMutes[room.id] == room.badges.isMuteShown {
                savedMutes[room.id] = nil
            }
        }
    }
    
    func setMuted(_ isMuted: Bool, roomID: String) async {
        mutedOverrides[roomID] = isMuted
        do {
            if isMuted {
                try await notificationSettings?.setNotificationMode(roomId: roomID, mode: .mute)
            } else {
                try await notificationSettings?.restoreDefaultNotificationMode(roomId: roomID)
            }
            // The room list may have shown the change already: then nothing would drop it here.
            if mutedOverrides[roomID] == isMuted {
                savedMutes[roomID] = isMuted
            }
        } catch {
            MXLog.error("Changing the notification mode failed: \(error)")
            // Unless another swipe has changed it since.
            if mutedOverrides[roomID] == isMuted {
                mutedOverrides[roomID] = savedMutes[roomID]
            }
        }
    }
    
    func hide(_ room: HomeScreenRoom) {
        hiddenRooms[room.id] = Self.fingerprint(of: room)
        userDefaults.set(hiddenRooms, forKey: hiddenRoomsKey)
    }
    
    private func dropPinnedOverride(roomID: String) {
        pinnedOverrides[roomID] = nil
        pinTimeoutTasks.removeValue(forKey: roomID)?.cancel()
    }
    
    /// Every page of `GET /groups`, for all cities; `false` when one of them failed.
    private func loadCatalogue(session: SelectSessionContext, runtime: SelectRuntime) async -> Bool {
        var loadedRoomIDs: Set<String> = []
        var cursor: String?
        repeat {
            switch await session.apiClient.groups(cityID: nil, query: nil, cursor: cursor, limit: 100) {
            case .success(let page):
                // Signed out while it was loading.
                guard runtime.sessionContext?.userID == session.userID else { return false }
                let groups = Dictionary(page.groups.map { ($0.roomID, $0) }) { first, _ in first }
                runtime.knownGroups.merge(groups) { _, new in new }
                // A page that repeats the earlier ones is the end, whatever its cursor says.
                cursor = loadedRoomIDs.isSuperset(of: groups.keys) ? nil : page.nextCursor
                loadedRoomIDs.formUnion(groups.keys)
            case .failure(let error):
                MXLog.error("Failed loading the groups of the chat list: \(error)")
                return false
            }
        } while cursor != nil
        return true
    }
    
    private func isHidden(_ room: HomeScreenRoom) -> Bool {
        hiddenRooms[room.id] == Self.fingerprint(of: room)
    }
    
    private static func isRoom(_ room: HomeScreenRoom, in cityID: String?, groups: [String: SelectGroupSummary]) -> Bool {
        guard let cityID, !room.isDirect, let group = groups[room.id] else { return true }
        return group.cityID == cityID
    }
    
    /// What changes when a chat gets a new message.
    private static func fingerprint(of room: HomeScreenRoom) -> String {
        "\(room.timestamp ?? "")|\(room.lastMessage.map { String($0.characters) } ?? "")"
    }
}

/// The rows on screen, reported to the room list as a range of indices in the upstream list.
struct SelectVisibleRows {
    private var ids: Set<String> = []
    
    mutating func appeared(_ id: String) {
        ids.insert(id)
    }
    
    mutating func disappeared(_ id: String) {
        ids.remove(id)
    }
    
    /// The range from the first to the last visible room in `rooms`; `nil` when none is visible.
    ///
    /// With a city chosen it reaches the end of `rooms`, so all the pages load: few rows may be left of each one, and the
    /// end of the list on screen says nothing about the upstream list. A range that starts at the top and ends earlier
    /// would also take the list back to its first page.
    func range(in rooms: [HomeScreenRoom], isFilteredByCity: Bool = false) -> Range<Int>? {
        let indices = rooms.indices.filter { ids.contains(rooms[$0].id) }
        if isFilteredByCity {
            return rooms.isEmpty ? nil : (indices.first ?? 0)..<rooms.count
        }
        guard let first = indices.first, let last = indices.last else { return nil }
        return first..<last + 1
    }
}
