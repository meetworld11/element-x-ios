//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import MatrixRustSDK

/// The Select hooks of a signed-in session (`UserHooks`).
nonisolated struct SelectUserSessionHook: UserSessionHookProtocol {
    func makeUserHooks(for clientProxy: ClientProxyProtocol) -> UserHooks {
        UserHooks(recoveryKeyScreenHook: SelectRecoveryKeyScreenHook())
    }
    
    func updateRestoredClient(_ client: ClientProtocol) async { }
    
    func configure(_ userSettings: UserSettings, forHomeserver homeserver: String) -> UserSettings {
        userSettings
    }
}
