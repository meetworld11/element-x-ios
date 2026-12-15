//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import Foundation
import Observation

/// Select's own app state that upstream knows nothing about, shared by our hooks and views.
@Observable
final class SelectRuntime {
    /// The signed-in session, `nil` while the app is in authentication.
    private(set) var sessionContext: SelectSessionContext?
    /// Switches the home tabs, set by the tabs hook for the session.
    @ObservationIgnored var selectTab: ((SelectTabKind) -> Void)?
    func startSession(_ context: SelectSessionContext) {
        sessionContext = context
    }
    
    func endSession() {
        sessionContext = nil
        selectTab = nil
    }
}

/// Per-session Select data. Grows with the platform role (P4.1).
struct SelectSessionContext {
    let userID: String
    /// The backend client authorised as this user.
    let apiClient: SelectAPIClientProtocol
    /// The verification and recovery key state, for the mandatory recovery key gate.
    var sessionSecurityState = CurrentValuePublisher<SessionSecurityState, Never>(.init(verificationState: .verified, recoveryState: .enabled))
    /// The platform role: the cached value first, then the backend's.
    var role = CurrentValueSubject<SelectPlatformRole, Never>(.model)
    /// Muting chats from the chat list.
    var notificationSettings: NotificationSettingsProxyProtocol?
}
