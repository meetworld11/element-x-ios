//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

// sourcery: AutoMockable
/// Signs in to the Select Matrix server with a JWT from the backend.
protocol SelectSessionLoginServiceProtocol {
    func login(jwt: String) async -> Result<UserSessionProtocol, AuthenticationServiceError>
}

struct SelectSessionLoginService: SelectSessionLoginServiceProtocol {
    let authenticationService: AuthenticationServiceProtocol
    /// The Matrix server name (`SELECT_SERVER_NAME`).
    let serverName: String
    
    func login(jwt: String) async -> Result<UserSessionProtocol, AuthenticationServiceError> {
        await authenticationService.login(customLogin: jwt, homeserver: serverName)
    }
}
