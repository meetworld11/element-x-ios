//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Testing

struct SelectWritePrivatelyTests {
    @Test("Power level 100 is an admin, 50 a moderator, the rest get no badge and no «Написать лично»")
    func roles() {
        #expect(SelectWritePrivately.role(powerLevel: 100) == .admin)
        #expect(SelectWritePrivately.role(powerLevel: 50) == .moderator)
        #expect(SelectWritePrivately.role(powerLevel: 0) == nil)
        #expect(SelectWritePrivately.role(powerLevel: nil) == nil)
    }
    
    @Test("The existing direct chat with the author opens, nothing is created")
    func existingChat() async {
        let clientProxy = ClientProxyMock(.init(userID: "@alice:select.test"))
        clientProxy.directRoomForUserIDClosure = { $0 == "@olga:select.test" ? .success("!dm") : .success(nil) }
        
        let roomID = await makeDirectChats(clientProxy).roomID(with: "@olga:select.test")
        
        #expect(roomID == "!dm")
        #expect(clientProxy.createRoomCallsCount == 0)
    }
    
    @Test("Without a direct chat, one is created with the author")
    func newChat() async {
        let clientProxy = ClientProxyMock(.init(userID: "@alice:select.test"))
        clientProxy.directRoomForUserIDReturnValue = .success(nil)
        clientProxy.createRoomReturnValue = .success("!new")
        
        let roomID = await makeDirectChats(clientProxy).roomID(with: "@olga:select.test")
        
        #expect(roomID == "!new")
        #expect(clientProxy.createRoomReceivedParameters == .directRoom(userID: "@olga:select.test"))
    }
    
    // MARK: - Helpers
    
    private func makeDirectChats(_ clientProxy: ClientProxyMock) -> SelectDirectChats {
        SelectDirectChats(clientProxy: clientProxy, startChatScreenHook: DefaultStartChatScreenHook())
    }
}
