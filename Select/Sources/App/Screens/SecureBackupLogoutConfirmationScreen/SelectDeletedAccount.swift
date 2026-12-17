//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// The account the user has just deleted. Upstream's settings only sign out through a sheet with questions about the
/// recovery key, which make no sense without the account: the sheet signs out by itself instead.
final class SelectDeletedAccount {
    var userID: String?
    
    nonisolated init() { }
    
    func signOut(_ context: SecureBackupLogoutConfirmationScreenViewModel.Context) {
        let savesKeysFirst = context.viewState.mode == .saveRecoveryKey
        context.send(viewAction: .logout)
        if savesKeysFirst {
            // The first one starts saving the last keys, which a deleted account can't; the second one doesn't wait for it.
            context.send(viewAction: .logout)
        }
    }
}
