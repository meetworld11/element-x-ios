//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
@testable import ElementX
import Testing

struct SelectRoomModelTests {
    private let runtime = SelectRuntime()
    private let apiClient = SelectAPIClientMock(.existingUser)
    
    @Test("The subtitle is the group's city and size, with the live number of members without the bot")
    func subtitle() async throws {
        let bot = RoomMemberProxyMock(with: .init(userID: "@select:select.test", membership: .join))
        let room = JoinedRoomProxyMock(.init(id: "!group", activeRoomCallParticipants: ["@olga:select.test", "@olga:select.test", "@igor:select.test"],
                                             members: [.mockMe, .mockAlice, bot]))
        let groupRooms = GroupRoomsMock(joinedRoomIDs: ["!group"])
        groupRooms.rooms["!group"] = room
        startSession(groupRooms: groupRooms)
        runtime.knownGroups["!group"] = makeGroup(memberCount: 1548)
        runtime.cityNames = ["moscow": "Москва"]
        let model = SelectRoomModel(roomID: "!group", runtime: runtime)
        #expect(model.groupSubtitle(hasBot: true) == "Москва · \(SL10n.screenSelectGroupMembers(1548))")
        
        let deferred = deferFulfillment(model.observe(\.callParticipantCount)) { $0 == 2 }
        let observation = Task { await model.observeRoom() }
        try await deferred.fulfill()
        observation.cancel()
        
        #expect(model.groupSubtitle(hasBot: true) == "Москва · \(SL10n.screenSelectGroupMembers(2))")
        #expect(model.groupSubtitle(hasBot: false) == "Москва · \(SL10n.screenSelectGroupMembers(3))")
    }
    
    @Test("A group opened from the chats is found by its name, and the cities load with it")
    func loadGroup() async {
        startSession()
        apiClient.groupsCityIDQueryCursorLimitReturnValue = .success(SelectGroupPage(groups: [makeGroup(roomID: "!other"), makeGroup(kind: .open)]))
        apiClient.citiesReturnValue = .success([SelectCity(id: "moscow", name: "Москва", groupCount: 1)])
        let model = SelectRoomModel(roomID: "!group", runtime: runtime)
        #expect(model.group == nil)
        #expect(model.groupSubtitle(hasBot: false) == nil)
        
        await model.loadGroup(named: String(repeating: "я", count: 100))
        
        #expect(apiClient.groupsCityIDQueryCursorLimitReceivedArguments?.query?.count == 64)
        #expect(model.group?.kind == .open)
        #expect(model.groupSubtitle(hasBot: false) == "Москва · \(SL10n.screenSelectGroupMembers(12))")
    }
    
    @Test("A group that loads after another user signed in isn't kept")
    func loadGroupAfterTheSession() async {
        startSession()
        let page = SelectGroupPage(groups: [makeGroup()])
        apiClient.groupsCityIDQueryCursorLimitClosure = { _, _, _, _ in
            await MainActor.run { [runtime] in
                runtime.endSession()
                runtime.startSession(SelectSessionContext(userID: "@other:select.test", apiClient: SelectAPIClientMock(.existingUser)))
            }
            return .success(page)
        }
        
        await SelectRoomModel(roomID: "!group", runtime: runtime).loadGroup(named: "Ужины в центре")
        
        #expect(apiClient.groupsCityIDQueryCursorLimitCallsCount == 1)
        #expect(runtime.knownGroups.isEmpty)
        #expect(!apiClient.citiesCalled)
    }
    
    @Test("Unblocking takes the person off the list at once, unless it fails")
    func unblock() async {
        let blockedUsers = BlockedUsersMock(userIDs: ["@anna:select.test"])
        let model = SelectRoomModel(roomID: "!dm", runtime: runtime, blockedUsers: blockedUsers)
        #expect(model.blockedUserIDs == ["@anna:select.test"])
        
        blockedUsers.canUnblock = false
        #expect(await !model.unblock("@anna:select.test"))
        #expect(model.blockedUserIDs == ["@anna:select.test"])
        
        blockedUsers.canUnblock = true
        #expect(await model.unblock("@anna:select.test"))
        #expect(model.blockedUserIDs.isEmpty)
        #expect(!model.isUnblocking)
    }
    
    @Test("Someone blocked on another screen is blocked in the open chat")
    func blockedElsewhere() async throws {
        let blockedUsers = BlockedUsersMock(userIDs: nil)
        let model = SelectRoomModel(roomID: "!dm", runtime: runtime, blockedUsers: blockedUsers)
        #expect(model.blockedUserIDs.isEmpty)
        
        let deferred = deferFulfillment(model.observe(\.blockedUserIDs)) { $0 == ["@anna:select.test"] }
        let observation = Task { await model.observeBlockedUsers() }
        blockedUsers.userIDs.send(["@anna:select.test"])
        try await deferred.fulfill()
        observation.cancel()
    }
    
    // MARK: - Helpers
    
    private func startSession(groupRooms: SelectGroupRoomsProtocol? = nil) {
        runtime.startSession(SelectSessionContext(userID: "@me:select.test", apiClient: apiClient, groupRooms: groupRooms))
    }
    
    private func makeGroup(roomID: String = "!group", kind: SelectGroupKind = .closed, memberCount: Int = 12) -> SelectGroupSummary {
        SelectGroupSummary(groupID: roomID, roomID: roomID, kind: kind, name: "Ужины в центре", cityID: "moscow", memberCount: memberCount, myStatus: .joined)
    }
}

private final class BlockedUsersMock: SelectBlockedUsersProtocol {
    let userIDs: CurrentValueSubject<[String]?, Never>
    var canUnblock = true
    
    init(userIDs: [String]?) {
        self.userIDs = CurrentValueSubject(userIDs)
    }
    
    var userIDsPublisher: CurrentValuePublisher<[String]?, Never> {
        userIDs.asCurrentValuePublisher()
    }
    
    func unblock(_ userID: String) async -> Bool {
        canUnblock
    }
}
