//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Observation

/// Select's own app state that upstream knows nothing about, shared by our hooks and views.
@Observable
final class SelectRuntime {
    /// The signed-in session, `nil` while the app is in authentication.
    private(set) var sessionContext: SelectSessionContext?
    
    func startSession(_ context: SelectSessionContext) {
        sessionContext = context
    }
    
    func endSession() {
        sessionContext = nil
    }
}

/// Per-session Select data. Grows with the platform role (P4.1).
struct SelectSessionContext {
    let userID: String
    /// The backend client authorised as this user.
    let apiClient: SelectAPIClientProtocol
}
