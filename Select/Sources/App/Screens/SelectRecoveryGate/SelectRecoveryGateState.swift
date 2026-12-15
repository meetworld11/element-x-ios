//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// What the mandatory recovery key gate shows over a screen (plan P4.1, AC-C22).
enum SelectRecoveryGateState: Equatable {
    /// The key is set up, or its state isn't known yet (no flash while it loads).
    case hidden
    /// No key yet: the only way on is to create one.
    case setUp
    /// The key exists but this device hasn't confirmed it: enter it or reset by a WhatsApp code.
    case confirm
    
    init(_ securityState: SessionSecurityState) {
        switch securityState.recoveryState {
        case .disabled:
            self = .setUp
        case .incomplete:
            self = .confirm
        case .enabled, .unknown, .settingUp:
            self = .hidden
        }
    }
}

/// What the user picked on the gate; the screen sends the matching upstream action.
enum SelectRecoveryGateAction {
    case setUpRecovery
    case confirmRecoveryKey
    case resetEncryption
}
