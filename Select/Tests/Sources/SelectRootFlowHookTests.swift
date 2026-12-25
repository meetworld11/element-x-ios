//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
@testable import ElementX
import Testing

struct SelectRootFlowHookTests {
    @Test("A session fills the context with the user's client")
    func userSession() {
        let runtime = SelectRuntime()
        let apiClient = SelectAPIClientMock(.existingUser)
        var requestedUserIDs: [String?] = []
        let hook = SelectRootFlowHook(runtime: runtime, apiClientFactory: SelectAPIClientFactory { userID in
            requestedUserIDs.append(userID)
            return apiClient
        })
        
        hook.configure(for: .userSession(makeUserSession(userID: "@alice:select.test")))
        
        #expect(runtime.sessionContext?.userID == "@alice:select.test")
        #expect(runtime.sessionContext?.apiClient as? SelectAPIClientMock === apiClient)
        #expect(requestedUserIDs == ["@alice:select.test"])
    }
    
    @Test("The analytics is off without asking")
    func analytics() {
        let userSession = makeUserSession(userID: "@alice:select.test")
        userSession.userSettings.app.analyticsConsentState = .unknown
        
        SelectRootFlowHook(runtime: SelectRuntime(), apiClientFactory: .mock(SelectAPIClientMock(.existingUser))).configure(for: .userSession(userSession))
        
        #expect(userSession.userSettings.app.analyticsConsentState == .optedOut)
    }
    
    @Test("Going back to authentication clears the context")
    func authentication() {
        let runtime = SelectRuntime()
        let hook = SelectRootFlowHook(runtime: runtime, apiClientFactory: .mock(SelectAPIClientMock(.existingUser)))
        hook.configure(for: .userSession(makeUserSession(userID: "@alice:select.test")))
        
        hook.configure(for: .authentication)
        
        #expect(runtime.sessionContext == nil)
    }
    
    @Test("The tasks of a session are cancelled when it ends or another one starts", arguments: [true, false])
    func sessionTasks(isReplaced: Bool) async throws {
        let runtime = SelectRuntime()
        let context = SelectSessionContext(userID: "@alice:select.test", apiClient: SelectAPIClientMock(.existingUser))
        runtime.startSession(context)
        let events = PassthroughSubject<Void, Never>()
        let isCancelled = CurrentValueSubject<Bool?, Never>(nil)
        let started = deferFulfillment(isCancelled) { $0 == false }
        runtime.runInSession {
            isCancelled.send(Task.isCancelled)
            // Ends only with the cancellation.
            for await _ in events.values { }
            isCancelled.send(Task.isCancelled)
        }
        try await started.fulfill()
        
        let cancelled = deferFulfillment(isCancelled) { $0 == true }
        if isReplaced {
            runtime.startSession(context)
        } else {
            runtime.endSession()
        }
        try await cancelled.fulfill()
    }
    
    @Test("An empty room list is published once it has loaded")
    func emptyRoomList() async {
        let provider = RoomSummaryProviderMock(.init(state: .loading))
        let state = CurrentValueSubject<RoomSummaryProviderState, Never>(.notLoaded)
        provider.statePublisher = state.asCurrentValuePublisher()
        
        async let published: Void = SelectRootFlowHook.publishEmptyRoomList(of: provider)
        state.send(.loaded(totalNumberOfRooms: 0))
        await published
        
        #expect(provider.setFilterReceivedInvocations == [.excludeAll, .all(filters: [])])
    }
    
    @Test("A room list with rooms is left alone")
    func roomListWithRooms() async {
        let provider = RoomSummaryProviderMock(.init(state: .loaded(.mockRooms)))
        
        await SelectRootFlowHook.publishEmptyRoomList(of: provider)
        
        #expect(!provider.setFilterCalled)
    }
    
    // MARK: - Helpers
    
    private func makeUserSession(userID: String) -> UserSessionMock {
        UserSessionMock(.init(clientProxy: ClientProxyMock(.init(userID: userID))))
    }
}
