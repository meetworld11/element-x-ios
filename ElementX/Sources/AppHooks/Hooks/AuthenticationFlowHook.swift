//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import Foundation

/// A flow that signs the user in and reports the new session to the root flow.
protocol AuthenticationFlowCoordinatorProtocol: FlowCoordinatorProtocol {
    var actionsPublisher: AnyPublisher<AuthenticationFlowCoordinatorAction, Never> { get }
    func handleOAuthCallbackURL(_ url: URL)
}

/// What the root flow hands to the authentication flow it starts.
struct AuthenticationFlowParameters {
    let authenticationService: AuthenticationServiceProtocol
    let isAddingAccount: Bool
    let navigationStackCoordinator: NavigationStackCoordinator
    let bugReportService: BugReportServiceProtocol
    let appMediator: AppMediatorProtocol
    let appSettings: AppSettings
    let appHooks: AppHooks
    let userIndicatorController: UserIndicatorControllerProtocol
}

/// Lets a downstream build replace the authentication flow the root flow starts.
nonisolated protocol AuthenticationFlowHookProtocol: Sendable {
    @MainActor func makeFlowCoordinator(parameters: AuthenticationFlowParameters) -> AuthenticationFlowCoordinatorProtocol
}

struct DefaultAuthenticationFlowHook: AuthenticationFlowHookProtocol {
    func makeFlowCoordinator(parameters: AuthenticationFlowParameters) -> AuthenticationFlowCoordinatorProtocol {
        AuthenticationFlowCoordinator(authenticationService: parameters.authenticationService,
                                      isAddingAccount: parameters.isAddingAccount,
                                      navigationStackCoordinator: parameters.navigationStackCoordinator,
                                      bugReportService: parameters.bugReportService,
                                      appMediator: parameters.appMediator,
                                      appSettings: parameters.appSettings,
                                      appHooks: parameters.appHooks,
                                      userIndicatorController: parameters.userIndicatorController)
    }
}
