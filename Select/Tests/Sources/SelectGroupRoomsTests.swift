//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
@testable import ElementX
import Foundation
import MatrixRustSDK
import MatrixRustSDKMocks
import Testing

struct SelectGroupRoomsTests {
    @Test("A group room counts as joined only once the user is in it, and the admin gets its proxy")
    func rooms() async {
        let clientProxy = ClientProxyMock(.init(userID: "@alice:select.test"))
        let group = JoinedRoomProxyMock(.init(id: "!group"))
        clientProxy.roomForIdentifierClosure = { $0 == "!group" ? .joined(group) : nil }
        let rooms = makeRooms(clientProxy)
        
        #expect(await rooms.isJoined("!group"))
        #expect(await !rooms.isJoined("!other"))
        #expect(await rooms.room("!group") != nil)
        #expect(await rooms.room("!other") == nil)
    }
    
    @Test("Joining reports whether it worked")
    func join() async {
        let clientProxy = ClientProxyMock(.init(userID: "@alice:select.test"))
        clientProxy.joinRoomViaClosure = { roomID, _ in roomID == "!group" ? .success(()) : .failure(.sdkError(ClientProxyMockError.generic)) }
        let rooms = makeRooms(clientProxy)
        
        #expect(await rooms.join("!group"))
        #expect(await !rooms.join("!closed"))
    }
    
    @Test("Data that isn't an image gives no cover")
    func badCover() async {
        let rooms = makeRooms(ClientProxyMock(.init(userID: "@alice:select.test")))
        
        #expect(await rooms.uploadCover(Data("not an image".utf8)) == nil)
    }
    
    @Test("The join requests come once the room list has the room, on every change, until the observation goes")
    func joinRequests() async throws {
        let room = RoomSDKMock(.init())
        let handle = TaskHandleSDKMock()
        room.subscribeToKnockRequestsListenerReturnValue = handle
        let roomList = CurrentValueSubject<[RoomSummary], Never>([])
        let rooms = makeRooms(makeClientProxy(roomList: roomList))
        let updates = PassthroughSubject<[String], Never>()
        
        let first = deferFulfillment(updates) { _ in true }
        let observation = rooms.observeJoinRequests("!group") { updates.send($0.map(\.userID)) }
        await waitForConfirmation("Subscribed to the join requests", timeout: .seconds(10)) { confirmation in
            room.subscribeToKnockRequestsListenerClosure = { listener in
                listener.call(joinRequests: [.mock(userID: "@anna:select.test")])
                confirmation()
                return handle
            }
            #expect(!room.subscribeToKnockRequestsListenerCalled, "The room isn't in the list yet")
            roomList.send([makeSummary(id: "!other", room: RoomSDKMock(.init())), makeSummary(id: "!group", room: room)])
        }
        #expect(try await first.fulfill() == ["@anna:select.test"])
        
        let listener = try #require(room.subscribeToKnockRequestsListenerReceivedListener)
        let second = deferFulfillment(updates) { _ in true }
        listener.call(joinRequests: [.mock(userID: "@anna:select.test"), .mock(userID: "@igor:select.test")])
        #expect(try await second.fulfill() == ["@anna:select.test", "@igor:select.test"])
        
        await waitForConfirmation("The subscription is cancelled", timeout: .seconds(10)) { confirmation in
            handle.cancelClosure = { confirmation() }
            observation.cancel()
        }
    }
    
    @Test("Following the join requests starts again after a failure")
    func joinRequestsRetry() async throws {
        let room = RoomSDKMock(.init())
        room.idReturnValue = "!group"
        room.subscribeToKnockRequestsListenerClosure = { [unowned room] listener in
            guard room.subscribeToKnockRequestsListenerCallsCount > 1 else { throw ClientProxyMockError.generic }
            listener.call(joinRequests: [.mock(userID: "@anna:select.test")])
            return TaskHandleSDKMock()
        }
        let rooms = makeRooms(makeClientProxy(roomList: .init([makeSummary(id: "!group", room: room)])), joinRequestsRetryInterval: .milliseconds(10))
        let updates = PassthroughSubject<[String], Never>()
        
        let deferred = deferFulfillment(updates) { _ in true }
        let observation = rooms.observeJoinRequests("!group") { updates.send($0.map(\.userID)) }
        defer { observation.cancel() }
        
        #expect(try await deferred.fulfill() == ["@anna:select.test"])
        #expect(room.subscribeToKnockRequestsListenerCallsCount == 2)
    }
    
    // MARK: - Helpers
    
    private func makeRooms(_ clientProxy: ClientProxyMock, joinRequestsRetryInterval: Duration = .seconds(10)) -> SelectGroupRooms {
        SelectGroupRooms(clientProxy: clientProxy, userSettings: .mock(), joinRequestsRetryInterval: joinRequestsRetryInterval)
    }
    
    private func makeClientProxy(roomList: CurrentValueSubject<[RoomSummary], Never>) -> ClientProxyMock {
        let provider = RoomSummaryProviderMock(.init())
        provider.roomListPublisher = roomList.asCurrentValuePublisher()
        let clientProxy = ClientProxyMock(.init(userID: "@alice:select.test"))
        clientProxy.staticRoomSummaryProvider = provider
        return clientProxy
    }
    
    /// `RoomSummary.mock` has a room of its own.
    private func makeSummary(id: String, room: RoomSDKMock) -> RoomSummary {
        RoomSummary(room: room, id: id, joinRequestType: nil, isJoined: true, name: id, isDirect: false, isSpace: false, avatarURL: nil, heroes: [],
                    activeMembersCount: 0, lastMessage: nil, lastMessageDate: nil, lastMessageState: nil, unreadMessagesCount: 0, unreadMentionsCount: 0,
                    unreadNotificationsCount: 0, notificationMode: .allMessages, canonicalAlias: nil, alternativeAliases: [], hasOngoingCall: false,
                    activeCallIntent: nil, isMarkedUnread: false, isFavourite: false, isTombstoned: false)
    }
}

private extension KnockRequest {
    static func mock(userID: String) -> KnockRequest {
        KnockRequest(eventId: "$\(userID)", userId: userID, roomId: "!group", displayName: nil, avatarUrl: nil, reason: nil, timestamp: nil, isSeen: false,
                     actions: KnockRequestActionsSDKMock())
    }
}
