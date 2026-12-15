//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Foundation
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
    
    // MARK: - Helpers
    
    private func makeRooms(_ clientProxy: ClientProxyMock) -> SelectGroupRooms {
        SelectGroupRooms(clientProxy: clientProxy, userSettings: .mock())
    }
}
