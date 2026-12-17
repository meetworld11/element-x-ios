//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
@testable import ElementX
import Testing

struct SelectDeletedAccountTests {
    @Test("A deleted account signs out at once, without waiting for its keys to be saved",
          arguments: [SecureBackupLogoutConfirmationScreenViewMode.confirmationOnly, .noRecovery, .saveRecoveryKey])
    func signOut(mode: SecureBackupLogoutConfirmationScreenViewMode) async throws {
        let secureBackupController = SecureBackupControllerMock()
        secureBackupController.keyBackupState = CurrentValueSubject<SecureBackupKeyBackupState, Never>(.enabled).asCurrentValuePublisher()
        // The server doesn't know the account any more: saving never ends.
        secureBackupController.waitForKeyBackupUploadUploadStateSubjectClosure = { _ in await withUnsafeContinuation { _ in } }
        let clientProxy = ClientProxyMock(.init())
        clientProxy.secureBackupController = secureBackupController
        let viewModel = SecureBackupLogoutConfirmationScreenViewModel(userSession: UserSessionMock(.init(clientProxy: clientProxy)), mode: mode)
        
        let deferred = deferFulfillment(viewModel.actions) { action in
            switch action {
            case .logout: true
            default: false
            }
        }
        SelectDeletedAccount().signOut(viewModel.context)
        try await deferred.fulfill()
    }
}
