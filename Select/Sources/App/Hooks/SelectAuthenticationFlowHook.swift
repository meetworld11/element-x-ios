//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// Replaces the upstream sign-in (server, password, OAuth) with Select's: a WhatsApp code and a JWT.
struct SelectAuthenticationFlowHook: AuthenticationFlowHookProtocol {
    let serverName: String
    let apiClientFactory: SelectAPIClientFactory
    let registrationStore: SelectRegistrationStoreProtocol
    let runtime: SelectRuntime
    
    func makeFlowCoordinator(parameters: AuthenticationFlowParameters) -> AuthenticationFlowCoordinatorProtocol {
        SelectAuthenticationFlowCoordinator(navigationStackCoordinator: parameters.navigationStackCoordinator,
                                            apiClient: apiClientFactory.makeClient(nil),
                                            sessionLoginService: SelectSessionLoginService(authenticationService: parameters.authenticationService,
                                                                                           serverName: serverName),
                                            registrationStore: registrationStore,
                                            runtime: runtime,
                                            links: SelectLinks(serverName: serverName))
    }
}
