//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// Registers the Select hooks at start-up of the app, the NSE and the Share Extension.
///
/// This method is the witness for `AppHooksProtocol.setUp()`, replacing the upstream no-op default.
nonisolated extension AppHooks {
    func setUp() {
        #if IS_MAIN_APP
        // Every call site (`AppCoordinator.init`) runs on the main thread.
        MainActor.assumeIsolated {
            SelectTheme.apply()
            SelectHooks.register(on: self, dependencies: .live())
        }
        #endif
    }
}
