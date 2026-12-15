//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// Keeps `SelectRuntime` in step with the root flow: fills the session context before any session UI is built
/// and clears it when the app goes back to authentication.
struct SelectRootFlowHook: RootFlowHookProtocol {
    let runtime: SelectRuntime
    let apiClientFactory: SelectAPIClientFactory
    var pendingAvatar: SelectPendingAvatar?
    
    func configure(for state: RootFlowHookState) {
        switch state {
        case .authentication:
            runtime.endSession()
        case .userSession(let userSession):
            let userID = userSession.clientProxy.userID
            runtime.startSession(SelectSessionContext(userID: userID,
                                                      apiClient: apiClientFactory.makeClient(userID),
                                                      sessionSecurityState: userSession.sessionSecurityStatePublisher))
            if let pendingAvatar, pendingAvatar.isPending {
                Task { await pendingAvatar.upload(using: userSession) }
            }
        }
    }
}
