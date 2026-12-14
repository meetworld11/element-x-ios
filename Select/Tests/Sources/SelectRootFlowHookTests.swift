//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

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
    func authenticationClearsTheContext() {
        let runtime = SelectRuntime()
        let hook = SelectRootFlowHook(runtime: runtime, apiClientFactory: .mock(SelectAPIClientMock(.existingUser)))
        hook.configure(for: .userSession(makeUserSession(userID: "@alice:select.test")))
        
        hook.configure(for: .authentication)
        
        #expect(runtime.sessionContext == nil)
    }
    
    // MARK: - Helpers
    
    private func makeUserSession(userID: String) -> UserSessionMock {
        UserSessionMock(.init(clientProxy: ClientProxyMock(.init(userID: userID))))
    }
}
