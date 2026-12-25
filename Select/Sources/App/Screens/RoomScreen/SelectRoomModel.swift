//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Observation

/// What the chat shows besides the upstream view states: the group's city and size, the people in the call, and
/// whether the user blocked the other person of a direct chat.
@Observable
final class SelectRoomModel {
    let roomID: String
    /// The people in the call in progress; 0 while unknown.
    private(set) var callParticipantCount: Int
    private(set) var blockedUserIDs: Set<String>
    private(set) var isUnblocking = false
    /// Counts the bot too. `nil` until the room has loaded.
    private var joinedMemberCount: Int?
    
    @ObservationIgnored private let runtime: SelectRuntime
    @ObservationIgnored private let blockedUsers: SelectBlockedUsersProtocol?
    /// Publishes its info only while it's alive.
    @ObservationIgnored private var roomProxy: JoinedRoomProxyProtocol?
    
    /// `callParticipantCount` is what shows before the room loads, for previews.
    init(roomID: String, runtime: SelectRuntime, blockedUsers: SelectBlockedUsersProtocol? = nil, callParticipantCount: Int = 0) {
        self.roomID = roomID
        self.runtime = runtime
        self.blockedUsers = blockedUsers
        self.callParticipantCount = callParticipantCount
        blockedUserIDs = Set(blockedUsers?.userIDsPublisher.value ?? [])
    }
    
    /// The group by the backend; `nil` in direct chats and until it loads.
    var group: SelectGroupSummary? {
        runtime.knownGroups[roomID]
    }
    
    /// «Москва · 1 548 участников»; `nil` until either is known. Nobody sees the bot as a member.
    func groupSubtitle(hasBot: Bool) -> String? {
        let memberCount = joinedMemberCount.map { hasBot ? $0 - 1 : $0 } ?? group?.memberCount
        let parts = [group.flatMap { runtime.cityNames[$0.cityID] }, memberCount.map(SL10n.screenSelectGroupMembers)].compactMap(\.self)
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
    
    /// Keeps the counts in step with the room.
    func observeRoom() async {
        guard let room = await runtime.sessionContext?.groupRooms?.room(roomID) else { return }
        roomProxy = room
        for await info in room.infoPublisher.values {
            joinedMemberCount = info.joinedMembersCount
            callParticipantCount = Set(info.activeRoomCallParticipants).count
        }
    }
    
    /// Loads the group's city and kind when the chat wasn't opened from a list of groups. The backend finds groups only by name,
    /// up to 64 characters of it.
    func loadGroup(named name: String) async {
        guard let session = runtime.sessionContext else { return }
        if group == nil {
            let result = await session.apiClient.groups(cityID: nil, query: String(name.prefix(64)), cursor: nil, limit: nil)
            // Another user may have signed in meanwhile.
            guard runtime.sessionContext?.userID == session.userID else { return }
            switch result {
            case .success(let page):
                runtime.knownGroups[roomID] = page.groups.first { $0.roomID == roomID }
            case .failure(let error):
                MXLog.error("Failed loading the group of \(roomID): \(error)")
            }
        }
        if runtime.cityNames.isEmpty, case let .success(cities) = await session.apiClient.cities(), runtime.sessionContext?.userID == session.userID {
            runtime.cityNames = Dictionary(cities.map { ($0.id, $0.name) }) { first, _ in first }
        }
    }
    
    func observeBlockedUsers() async {
        guard let blockedUsers else { return }
        for await userIDs in blockedUsers.userIDsPublisher.values {
            blockedUserIDs = Set(userIDs ?? [])
        }
    }
    
    /// `false` when that fails.
    func unblock(_ userID: String) async -> Bool {
        guard let blockedUsers else { return false }
        isUnblocking = true
        defer { isUnblocking = false }
        guard await blockedUsers.unblock(userID) else { return false }
        // The list itself arrives with the next sync.
        blockedUserIDs.remove(userID)
        return true
    }
}
