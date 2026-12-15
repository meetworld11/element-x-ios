//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Testing

struct SelectRecoveryGateTests {
    @Test("The gate follows the recovery state and never flashes while it loads",
          arguments: [(SecureBackupRecoveryState.unknown, SelectRecoveryGateState.hidden),
                      (.settingUp, .hidden),
                      (.enabled, .hidden),
                      (.disabled, .setUp),
                      (.incomplete, .confirm)])
    func state(recoveryState: SecureBackupRecoveryState, expected: SelectRecoveryGateState) {
        #expect(SelectRecoveryGateState(SessionSecurityState(verificationState: .verified, recoveryState: recoveryState)) == expected)
    }
    
    @Test("The home screen sends the upstream recovery actions from the gate")
    func homeScreenActions() {
        #expect(String(describing: SelectHomeScreen.viewAction(for: .setUpRecovery)) == "setupRecovery")
        #expect(String(describing: SelectHomeScreen.viewAction(for: .confirmRecoveryKey)) == "confirmRecoveryKey")
        #expect(String(describing: SelectHomeScreen.viewAction(for: .resetEncryption)) == "resetEncryption")
    }
    
    @Test("The root flow hook hands the session's security state to the gate")
    func runtimeSecurityState() {
        let runtime = SelectRuntime()
        let userSession = UserSessionMock(.init(clientProxy: ClientProxyMock(.init(userID: "@alice:select.test"))))
        userSession.sessionSecurityStatePublisher = .init(SessionSecurityState(verificationState: .verified, recoveryState: .disabled))
        
        SelectRootFlowHook(runtime: runtime, apiClientFactory: .mock(SelectAPIClientMock(.existingUser))).configure(for: .userSession(userSession))
        
        #expect(runtime.sessionContext?.sessionSecurityState.value.recoveryState == .disabled)
    }
}
