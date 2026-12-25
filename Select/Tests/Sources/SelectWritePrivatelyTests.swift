//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Testing

struct SelectWritePrivatelyTests {
    @Test("The button is under the last message of a run by anyone else in a group, with or without a role")
    func offered() {
        let incoming = textItem(isOutgoing: false)
        
        #expect(SelectWritePrivately.isOffered(for: incoming, isDM: false, groupStyle: .single))
        #expect(SelectWritePrivately.isOffered(for: incoming, isDM: false, groupStyle: .last))
        #expect(!SelectWritePrivately.isOffered(for: incoming, isDM: false, groupStyle: .first))
        #expect(!SelectWritePrivately.isOffered(for: incoming, isDM: false, groupStyle: .middle))
        #expect(!SelectWritePrivately.isOffered(for: incoming, isDM: true, groupStyle: .single))
        #expect(!SelectWritePrivately.isOffered(for: textItem(isOutgoing: true), isDM: false, groupStyle: .single))
    }
    
    @Test("The badge: the role in the group comes first, then a Manager of the platform; the rest have none")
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
        
        let roomID = await makeDirectChats(clientProxy).findOrCreateRoom(with: "@olga:select.test")
        
        #expect(roomID == "!dm")
        #expect(clientProxy.createRoomCallsCount == 0)
    }
    
    @Test("Without a direct chat, one is created with the author")
    func newChat() async {
        let clientProxy = ClientProxyMock(.init(userID: "@alice:select.test"))
        clientProxy.directRoomForUserIDReturnValue = .success(nil)
        clientProxy.createRoomReturnValue = .success("!new")
        
        let roomID = await makeDirectChats(clientProxy).findOrCreateRoom(with: "@olga:select.test")
        
        #expect(roomID == "!new")
        #expect(clientProxy.createRoomReceivedParameters == .directRoom(userID: "@olga:select.test"))
    }
    
    @Test("Two taps in a row create one chat; after a failure the next one tries again")
    func repeatedTaps() async {
        let clientProxy = ClientProxyMock(.init(userID: "@alice:select.test"))
        clientProxy.directRoomForUserIDReturnValue = .success(nil)
        clientProxy.createRoomReturnValue = .failure(.sdkError(ClientProxyMockError.generic))
        let directChats = makeDirectChats(clientProxy)
        #expect(await directChats.findOrCreateRoom(with: "@olga:select.test") == nil)
        #expect(clientProxy.createRoomCallsCount == 1)
        
        clientProxy.createRoomReturnValue = .success("!new")
        async let first = directChats.findOrCreateRoom(with: "@olga:select.test")
        async let second = directChats.findOrCreateRoom(with: "@olga:select.test")
        let roomIDs = await [first, second]
        
        #expect(roomIDs == ["!new", "!new"])
        #expect(clientProxy.createRoomCallsCount == 2)
    }
    
    // MARK: - Helpers
    
    private func textItem(isOutgoing: Bool) -> TextRoomTimelineItem {
        TextRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: isOutgoing, isEditable: isOutgoing, canBeRepliedTo: true,
                             sender: .init(id: isOutgoing ? "@alice:select.test" : "@maria:select.test"), content: .init(body: "Кто будет в пятницу?"))
    }
    
    private func makeDirectChats(_ clientProxy: ClientProxyMock) -> SelectDirectChats {
        SelectDirectChats(clientProxy: clientProxy, startChatScreenHook: DefaultStartChatScreenHook())
    }
}
