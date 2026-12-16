//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Testing

struct SelectWritePrivatelyTests {
    @Test("The role in the group comes first, then a Manager of the platform; the rest get no «Написать лично»")
    func roles() {
        #expect(SelectWritePrivately.role(powerLevel: 100, platformRole: .manager) == .admin)
        #expect(SelectWritePrivately.role(powerLevel: 50, platformRole: .model) == .moderator)
        #expect(SelectWritePrivately.role(powerLevel: 0, platformRole: .manager) == .manager)
        #expect(SelectWritePrivately.role(powerLevel: nil, platformRole: .manager) == .manager)
        #expect(SelectWritePrivately.role(powerLevel: 0, platformRole: .model) == nil)
        #expect(SelectWritePrivately.role(powerLevel: nil, platformRole: nil) == nil)
    }
    
    @Test("Senders on the screen are asked in one request, each once")
    func senderRolesBatch() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.rolesUserIDsReturnValue = .success([.init(userID: "@olga:select.test", role: .manager)])
        let senderRoles = SelectSenderRoles()
        
        async let first: Void = senderRoles.load("@olga:select.test", using: apiClient)
        async let second: Void = senderRoles.load("@maria:select.test", using: apiClient)
        _ = await (first, second)
        await senderRoles.load("@olga:select.test", using: apiClient)
        
        #expect(apiClient.rolesUserIDsCallsCount == 1)
        #expect(Set(apiClient.rolesUserIDsReceivedUserIDs ?? []) == ["@olga:select.test", "@maria:select.test"])
        #expect(senderRoles.roles == ["@olga:select.test": .manager])
    }
    
    @Test("A failed request is made again")
    func senderRolesRetry() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.rolesUserIDsReturnValue = .failure(.serverUnavailable)
        let senderRoles = SelectSenderRoles(batchDelay: .zero)
        
        await senderRoles.load("@olga:select.test", using: apiClient)
        await senderRoles.load("@olga:select.test", using: apiClient)
        
        #expect(apiClient.rolesUserIDsCallsCount == 2)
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
