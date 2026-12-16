//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
@testable import ElementX
import Testing

struct SelectRootFlowHookTests {
    @Test
    func userSessionFillsTheContextWithTheUsersClient() {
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
    
    @Test
    func analyticsIsOffWithoutAsking() {
        let userSession = makeUserSession(userID: "@alice:select.test")
        userSession.userSettings.app.analyticsConsentState = .unknown
        
        SelectRootFlowHook(runtime: SelectRuntime(), apiClientFactory: .mock(SelectAPIClientMock(.existingUser))).configure(for: .userSession(userSession))
        
        #expect(userSession.userSettings.app.analyticsConsentState == .optedOut)
    }
    
    @Test
    func authenticationClearsTheContext() {
        let runtime = SelectRuntime()
        let hook = SelectRootFlowHook(runtime: runtime, apiClientFactory: .mock(SelectAPIClientMock(.existingUser)))
        hook.configure(for: .userSession(makeUserSession(userID: "@alice:select.test")))
        
        hook.configure(for: .authentication)
        
        #expect(runtime.sessionContext == nil)
    }
    
    @Test
    func emptyRoomListIsPublishedOnceLoaded() async {
        let provider = RoomSummaryProviderMock(.init(state: .loading))
        let state = CurrentValueSubject<RoomSummaryProviderState, Never>(.notLoaded)
        provider.statePublisher = state.asCurrentValuePublisher()
        
        async let published: Void = SelectRootFlowHook.publishEmptyRoomList(of: provider)
        state.send(.loaded(totalNumberOfRooms: 0))
        await published
        
        #expect(provider.setFilterReceivedInvocations == [.excludeAll, .all(filters: [])])
    }
    
    @Test
    func roomListWithRoomsIsLeftAlone() async {
        let provider = RoomSummaryProviderMock(.init(state: .loaded(.mockRooms)))
        
        await SelectRootFlowHook.publishEmptyRoomList(of: provider)
        
        #expect(!provider.setFilterCalled)
    }
    
    // MARK: - Helpers
    
    private func makeUserSession(userID: String) -> UserSessionMock {
        UserSessionMock(.init(clientProxy: ClientProxyMock(.init(userID: userID))))
    }
}
