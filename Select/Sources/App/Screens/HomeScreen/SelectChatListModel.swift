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
    
    var id: String {
        room.id
    }
}

/// The Select part of the chat list: pinned chats first, «Скрыть» locally, pin and mute shown before the server
/// confirms them (the upstream list catches up through the room list).
@Observable
final class SelectChatListModel {
    /// The `UserDefaults` suite of the chat list, cleared by the UI test root before each scenario.
    static let suiteName = "io.select.chats"
    
    private let userDefaults: UserDefaults
    private let hiddenRoomsKey: String
    private let notificationSettings: NotificationSettingsProxyProtocol?
    
    /// Hidden chats and what their last message was when hidden: a new message brings a chat back.
    private(set) var hiddenRooms: [String: String]
    private var pinnedOverrides: [String: Bool] = [:]
    private var mutedOverrides: [String: Bool] = [:]
    
    init(userID: String,
         userDefaults: UserDefaults = UserDefaults(suiteName: SelectChatListModel.suiteName) ?? .standard,
         notificationSettings: NotificationSettingsProxyProtocol?) {
        self.userDefaults = userDefaults
        hiddenRoomsKey = "select.hiddenRooms.\(userID)"
        self.notificationSettings = notificationSettings
        hiddenRooms = userDefaults.dictionary(forKey: hiddenRoomsKey) as? [String: String] ?? [:]
    }
    
    /// The visible chats, pinned ones first. A search shows every match in one list, hidden chats included.
    func sections(of rooms: [HomeScreenRoom], isSearching: Bool = false) -> (pinned: [SelectChatListRow], others: [SelectChatListRow]) {
        let rows = rooms
            .filter { room in isSearching || (hiddenRooms[room.id].map { $0 != Self.fingerprint(of: room) } ?? true) }
            .map { room in
                SelectChatListRow(room: room,
                                  isPinned: pinnedOverrides[room.id] ?? room.isFavourite,
                                  isMuted: mutedOverrides[room.id] ?? room.badges.isMuteShown)
            }
        guard !isSearching else { return ([], rows) }
        return (rows.filter(\.isPinned), rows.filter { !$0.isPinned })
    }
    
    /// Pinning is the upstream favourite: the caller sends `.markRoomAsFavourite`.
    func setPinned(_ isPinned: Bool, roomID: String) {
        pinnedOverrides[roomID] = isPinned
    }
    
    func setMuted(_ isMuted: Bool, roomID: String) async {
        mutedOverrides[roomID] = isMuted
        do {
            if isMuted {
                try await notificationSettings?.setNotificationMode(roomId: roomID, mode: .mute)
            } else {
                try await notificationSettings?.restoreDefaultNotificationMode(roomId: roomID)
            }
        } catch {
            MXLog.error("Changing the notification mode failed: \(error)")
            mutedOverrides[roomID] = !isMuted
        }
    }
    
    func hide(_ room: HomeScreenRoom) {
        hiddenRooms[room.id] = Self.fingerprint(of: room)
        userDefaults.set(hiddenRooms, forKey: hiddenRoomsKey)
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
    func range(in rooms: [HomeScreenRoom]) -> Range<Int>? {
        let indices = rooms.indices.filter { ids.contains(rooms[$0].id) }
        guard let first = indices.first, let last = indices.last else { return nil }
        return first..<last + 1
    }
}
