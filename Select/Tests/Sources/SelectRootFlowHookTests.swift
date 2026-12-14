//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Testing

struct SelectRootFlowHookTests {
    @Test
    func userSessionFillsTheContext() {
        let runtime = SelectRuntime()
        let hook = SelectRootFlowHook(runtime: runtime)
        
        hook.configure(for: .userSession(makeUserSession(userID: "@alice:select.test")))
        
        #expect(runtime.sessionContext == SelectSessionContext(userID: "@alice:select.test"))
    }
    
    @Test
    func authenticationClearsTheContext() {
        let runtime = SelectRuntime()
        let hook = SelectRootFlowHook(runtime: runtime)
        hook.configure(for: .userSession(makeUserSession(userID: "@alice:select.test")))
        
        hook.configure(for: .authentication)
        
        #expect(runtime.sessionContext == nil)
    }
    
    // MARK: - Helpers
    
    private func makeUserSession(userID: String) -> UserSessionMock {
        UserSessionMock(.init(clientProxy: ClientProxyMock(.init(userID: userID))))
    }
}
