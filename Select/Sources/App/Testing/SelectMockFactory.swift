//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import Foundation
import MatrixRustSDK
import MatrixRustSDKMocks

/// Builds the upstream mocks the Select test roots run on, wired to the same `AppHooks` as the root flow.
struct SelectMockFactory {
    /// The signed-in user of the scenarios.
    static let userID = "@alice:select.test"
    /// A JWT the mock homeserver refuses as a locked account (`M_USER_LOCKED`).
    static let lockedJWT = "locked"
    
    let appHooks: AppHooks
    let appSettings: AppSettings
    var serverName = "select.test"
    /// `.enabled` keeps the recovery key gate (P4.1) closed for every scenario that doesn't test it.
    var recoveryState = SecureBackupRecoveryState.enabled
    
    /// A signed-in session with mock rooms, past the upstream onboarding, using the Select user hooks.
    func makeUserSession(userID: String) -> UserSessionMock {
        let userSettings = appSettings.userSettings(for: userID)
        userSettings.account.hasRunIdentityConfirmationOnboarding = true
        userSettings.app.hasRunNotificationPermissionsOnboarding = true
        userSettings.app.analyticsConsentState = .optedOut
        
        let clientProxy = ClientProxyMock(.init(userID: userID,
                                                deviceID: "MOCKCLIENT",
                                                roomSummaryProvider: RoomSummaryProviderMock(.init(state: .loaded(.mockRooms)))))
        let userSession = UserSessionMock(.init(clientProxy: clientProxy,
                                                userSettings: userSettings,
                                                userHooks: appHooks.userSessionHook.makeUserHooks(for: clientProxy)))
        userSession.sessionSecurityStatePublisher = CurrentValueSubject(SessionSecurityState(verificationState: .verified, recoveryState: recoveryState))
            .asCurrentValuePublisher()
        return userSession
    }
    
    /// A factory whose `AuthenticationService` is real but talks to a mock client on the Select server.
    ///
    /// The service is built from the same instances the root flow coordinator passes to the factory.
    func makeAuthenticationServiceFactory(userSessionManager: UserSessionManagerProtocol) -> AuthenticationServiceFactoryMock {
        let client = ClientSDKMock(.init(serverName: serverName, homeserverURL: "https://matrix.\(serverName)", userID: Self.userID))
        client.customLoginWithJwtJwtInitialDeviceNameDeviceIdClosure = { jwt, _, _ in
            if jwt == Self.lockedJWT {
                throw ClientError.MatrixApi(kind: .userLocked, code: "M_USER_LOCKED", msg: "Locked", details: nil)
            }
        }
        let factory = AuthenticationServiceFactoryMock()
        factory.makeAuthenticationServiceUserSessionManagerEncryptionKeyProviderClassicAppManagerAppSettingsAppHooksTargetContextReturnValue =
            AuthenticationService(userSessionManager: userSessionManager,
                                  encryptionKeyProvider: EncryptionKeyProvider(),
                                  classicAppManager: nil,
                                  clientFactory: ClientFactoryMock(.init(homeserverClients: [serverName: client])),
                                  appSettings: appSettings,
                                  appHooks: appHooks,
                                  targetContext: .mock)
        return factory
    }
}
