//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
@testable import ElementX
import Testing

struct SelectGroupRequestsTests {
    static let ownUserID = "@alice:select.test"
    
    let dinners = SelectGroupRequestsTests.group("dinners")
    let walks = SelectGroupRequestsTests.group("walks")
    let anna = KnockRequestProxyMock(.init(eventID: "$1", userID: "@anna:select.test", displayName: "Анна"))
    let annaInWalks = KnockRequestProxyMock(.init(eventID: "$2", userID: "@anna:select.test", displayName: "Анна"))
    let igor = KnockRequestProxyMock(.init(eventID: "$3", userID: "@igor:select.test", displayName: "Игорь"))
    let groupRooms = GroupRoomsMock(joinedRoomIDs: [])
    let model: SelectGroupRequestsModel
    
    init() {
        groupRooms.rooms = [dinners.roomID: Self.room(dinners), walks.roomID: Self.room(walks)]
        groupRooms.joinRequests = [dinners.roomID: .init([anna]), walks.roomID: .init([annaInWalks, igor])]
        model = SelectGroupRequestsModel(groupRooms: groupRooms, ownUserID: Self.ownUserID)
    }
    
    @Test("The requests of all closed groups come group by group; an open group and one without a room have none")
    func load() async {
        let open = Self.group("open", kind: .open)
        groupRooms.rooms[open.roomID] = Self.room(open)
        groupRooms.joinRequests[open.roomID] = .init([igor])
        
        await model.load([dinners, open, Self.group("gone"), walks])
        
        #expect(model.groups.map(\.id) == ["dinners", "walks"])
        #expect(model.items.map(\.request.proxy.eventID) == ["$1", "$2", "$3"])
        #expect(Set(model.items.map(\.id)).count == 3, "Anna asks to join two groups")
        #expect(model.requestCount(of: "walks") == 2)
        #expect(model.requestCount(of: "open") == 0)
    }
    
    @Test("The filter leaves one group's requests and goes away with the group")
    func filter() async {
        await model.load([dinners, walks])
        model.selectedGroupID = "walks"
        #expect(model.items.map(\.request.name) == ["Анна", "Игорь"])
        #expect(model.items.allSatisfy { $0.group.id == "walks" })
        #expect(model.requestCount == 3, "The total ignores the filter")
        
        await model.load([dinners])
        
        #expect(model.selectedGroupID == nil)
        #expect(model.items.map(\.group.id) == ["dinners"])
    }
    
    @Test("Loading again keeps the rooms, refreshing takes them anew")
    func refresh() async {
        await model.load([dinners])
        await model.load([dinners])
        #expect(groupRooms.followedRoomIDs == [dinners.roomID])
        
        await model.load([dinners], isRefreshing: true)
        #expect(groupRooms.followedRoomIDs == [dinners.roomID, dinners.roomID])
        #expect(model.items.count == 1)
    }
    
    @Test("Following the requests leaves the sliding sync subscription to the open chat")
    func subscriptions() async throws {
        await model.load([dinners, walks])
        
        for room in groupRooms.rooms.values {
            #expect(try #require(room as? JoinedRoomProxyMock).subscribeForUpdatesCallsCount == 0)
        }
    }
    
    @Test("A cancelled load touches no more rooms and keeps the groups")
    func cancellation() async {
        await model.load([dinners])
        
        let cancelled = Task { await model.load([walks]) }
        cancelled.cancel()
        await cancelled.value
        
        #expect(groupRooms.requestedRoomIDs == [dinners.roomID])
        #expect(model.groups.map(\.id) == ["dinners"])
    }
    
    @Test("An answer goes to the request's own group")
    func answers() async throws {
        await model.load([dinners, walks])
        let room = try #require(groupRooms.rooms[walks.roomID] as? JoinedRoomProxyMock)
        room.kickUserReasonReturnValue = .success(())
        
        try await model.accept(#require(model.items.first))
        #expect(anna.acceptCallsCount == 1)
        #expect(annaInWalks.acceptCallsCount == 0)
        #expect(model.items.map(\.request.proxy.eventID) == ["$2", "$3"])
        
        try await model.decline(#require(model.items.last), reason: "Не подходит город")
        #expect(room.kickUserReasonReceivedArguments?.userID == "@igor:select.test")
        #expect(room.kickUserReasonReceivedArguments?.reason == "Не подходит город")
        #expect(model.items.map(\.request.proxy.eventID) == ["$2"])
        #expect(!model.isWorking)
    }
    
    @Test("A failed answer keeps the request and says so until dismissed")
    func failure() async throws {
        anna.acceptReturnValue = .failure(.sdkError(ClientProxyMockError.generic))
        await model.load([dinners])
        
        try await model.accept(#require(model.items.first))
        
        #expect(model.hasFailed)
        #expect(model.items.count == 1)
        model.dismissFailure()
        #expect(!model.hasFailed)
    }
    
    // MARK: - Helpers
    
    private static func group(_ id: String, kind: SelectGroupKind = .closed) -> SelectGroupSummary {
        SelectGroupSummary(groupID: id, roomID: "!\(id):select.test", kind: kind, name: id, cityID: "moscow", memberCount: 3, myStatus: .joined)
    }
    
    /// Not subscribed: like the real one, it sends no requests.
    private static func room(_ group: SelectGroupSummary) -> JoinedRoomProxyMock {
        JoinedRoomProxyMock(.init(id: group.roomID, name: group.name, knockRequestsState: .loading, ownUserID: ownUserID))
    }
}
