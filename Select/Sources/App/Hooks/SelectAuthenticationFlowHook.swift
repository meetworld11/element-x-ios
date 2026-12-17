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
    let pendingAvatar: SelectPendingAvatar
    let pendingContactsAccess: SelectPendingContactsAccess
    let roleCache: SelectRoleCache
    
    func makeFlowCoordinator(parameters: AuthenticationFlowParameters) -> AuthenticationFlowCoordinatorProtocol {
        SelectAuthenticationFlowCoordinator(navigationStackCoordinator: parameters.navigationStackCoordinator,
                                            apiClient: apiClientFactory.makeClient(nil),
                                            sessionLoginService: SelectSessionLoginService(authenticationService: parameters.authenticationService,
                                                                                           serverName: serverName),
                                            registrationStore: registrationStore,
                                            pendingAvatar: pendingAvatar,
                                            pendingContactsAccess: pendingContactsAccess,
                                            roleCache: roleCache,
                                            links: SelectLinks(serverName: serverName))
    }
}
