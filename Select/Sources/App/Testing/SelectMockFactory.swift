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
    
    /// A signed-in session with mock rooms, using the Select user hooks.
    ///
    /// By default it's past the upstream onboarding. With `needsOnboarding` it's an existing account on a new device:
    /// unverified until the recovery key is confirmed, then asked for notifications.
    func makeUserSession(userID: String, needsOnboarding: Bool = false) -> UserSessionMock {
        let userSettings = appSettings.userSettings(for: userID)
        userSettings.account.hasRunIdentityConfirmationOnboarding = !needsOnboarding
        userSettings.app.hasRunNotificationPermissionsOnboarding = !needsOnboarding
        userSettings.app.analyticsConsentState = .optedOut
        
        let clientProxy = ClientProxyMock(.init(userID: userID,
                                                deviceID: "MOCKCLIENT",
                                                roomSummaryProvider: RoomSummaryProviderMock(.init(state: .loaded(.mockRooms))),
                                                recoveryState: needsOnboarding ? .incomplete : recoveryState))
        // Forwarding lists the rooms from this provider.
        clientProxy.alternateRoomSummaryProvider = RoomSummaryProviderMock(.init(state: .loaded(.mockRooms)))
        let userSession = UserSessionMock(.init(clientProxy: clientProxy,
                                                userSettings: userSettings,
                                                userHooks: appHooks.userSessionHook.makeUserHooks(for: clientProxy)))
        let securityState = needsOnboarding ? SessionSecurityState(verificationState: .unverified, recoveryState: .incomplete)
            : SessionSecurityState(verificationState: .verified, recoveryState: recoveryState)
        let securityStateSubject = CurrentValueSubject<SessionSecurityState, Never>(securityState)
        userSession.sessionSecurityStatePublisher = securityStateSubject.asCurrentValuePublisher()
        
        // Confirming or creating the key completes the recovery, as the SDK reports it.
        if let secureBackupController = clientProxy.secureBackupController as? SecureBackupControllerMock {
            let completeRecovery = {
                securityStateSubject.send(SessionSecurityState(verificationState: .verified, recoveryState: .enabled))
            }
            secureBackupController.confirmRecoveryKeyClosure = { _ in
                completeRecovery()
                return .success(())
            }
            secureBackupController.activateRecoveryKeyClosure = {
                completeRecovery()
                return .success(())
            }
        }
        // Resetting the identity verifies the device and leaves it without a key, which then has to be set up.
        let identityResetHandle = IdentityResetHandleSDKMock(.init())
        identityResetHandle.resetAuthClosure = { _ in
            securityStateSubject.send(SessionSecurityState(verificationState: .verified, recoveryState: .disabled))
        }
        clientProxy.resetIdentityReturnValue = .success(identityResetHandle)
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
