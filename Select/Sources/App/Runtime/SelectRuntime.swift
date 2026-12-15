//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Observation

/// Select's own app state that upstream knows nothing about, shared by our hooks and views.
@Observable
final class SelectRuntime {
    /// The signed-in session, `nil` while the app is in authentication.
    private(set) var sessionContext: SelectSessionContext?
    /// The photo picked at registration, uploaded once the new session runs.
    var pendingAvatar: Data?
    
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
    /// The verification and recovery key state, for the mandatory recovery key gate.
    var sessionSecurityState = CurrentValuePublisher<SessionSecurityState, Never>(.init(verificationState: .verified, recoveryState: .enabled))
}
