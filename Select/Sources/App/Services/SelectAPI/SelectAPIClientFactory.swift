//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// Builds backend clients: one per signed-in user, and an anonymous one (`userID == nil`) for sign-in.
struct SelectAPIClientFactory {
    let makeClient: (_ userID: String?) -> SelectAPIClientProtocol
    
    /// Clients that share one service discovery and read the user's access token from the session keychain.
    static func live(serverName: String) -> SelectAPIClientFactory {
        let serviceDiscovery = SelectServiceDiscovery(serverName: serverName)
        let keychainController = KeychainController(service: .sessions, accessGroup: InfoPlistReader.main.keychainAccessGroupIdentifier)
        return SelectAPIClientFactory { userID in
            SelectAPIClient(serviceDiscovery: serviceDiscovery) {
                // Read on every request: the SDK writes refreshed tokens to the keychain.
                guard let userID else { return nil }
                return keychainController.restorationTokens().first { $0.userID == userID }?.restorationToken.session.accessToken
            }
        }
    }
}
