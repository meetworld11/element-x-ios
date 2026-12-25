//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import MatrixRustSDK
import MatrixRustSDKMocks
import Testing

/// The upstream JWT login added for Select (`AuthenticationService.login(customLogin:homeserver:)`) and the flow hook.
final class SelectAuthenticationTests {
    private var client: ClientSDKMock!
    private var userSessionManager: UserSessionManagerMock!
    private var service: AuthenticationService!
    
    init() {
        SelectHooks.reset()
    }
    
    isolated deinit {
        SelectHooks.reset()
    }
    
    @Test("A JWT login creates the session on the Select homeserver")
    func jwtLogin() async {
        setupService()
        
        let result = await service.login(customLogin: "jwt", homeserver: "select.test")
        
        #expect((try? result.get()) != nil)
        #expect(client.customLoginWithJwtJwtInitialDeviceNameDeviceIdReceivedArguments?.jwt == "jwt")
        #expect(userSessionManager.userSessionForSessionDirectoriesPassphraseCallsCount == 1)
    }
    
    @Test("A locked user is reported as a locked account, other errors as a failed login")
    func jwtLoginErrors() async {
        setupService()
        client.customLoginWithJwtJwtInitialDeviceNameDeviceIdThrowableError = ClientError.MatrixApi(kind: .userLocked, code: "M_USER_LOCKED", msg: "Locked", details: nil)
        #expect(await loginError() == .accountLocked)
        
        client.customLoginWithJwtJwtInitialDeviceNameDeviceIdThrowableError = ClientError.MatrixApi(kind: .forbidden, code: "M_FORBIDDEN", msg: "Forbidden", details: nil)
        #expect(await loginError() == .failedLoggingIn)
        #expect(!userSessionManager.userSessionForSessionDirectoriesPassphraseCalled)
    }
    
    @Test("Select registers its own authentication flow")
    func flowHook() {
        let appHooks = AppHooks()
        #expect(appHooks.authenticationFlowHook is DefaultAuthenticationFlowHook)
        
        SelectHooks.register(on: appHooks, dependencies: .init(runtime: SelectRuntime(),
                                                               serverName: "select.test",
                                                               apiClientFactory: .mock(SelectAPIClientMock(.existingUser))))
        
        let flow = appHooks.authenticationFlowHook.makeFlowCoordinator(parameters: .init(authenticationService: makeService(),
                                                                                         isAddingAccount: false,
                                                                                         navigationStackCoordinator: NavigationStackCoordinator(),
                                                                                         bugReportService: BugReportServiceMock(.init()),
                                                                                         appMediator: AppMediatorMock(.init()),
                                                                                         appSettings: .volatile(),
                                                                                         appHooks: appHooks,
                                                                                         userIndicatorController: UserIndicatorControllerMock()))
        #expect(flow is SelectAuthenticationFlowCoordinator)
    }
    
    // MARK: - Helpers
    
    private func setupService() {
        client = ClientSDKMock(.init(serverName: "select.test", homeserverURL: "https://matrix.select.test", userID: "@alice:select.test"))
        userSessionManager = UserSessionManagerMock(.init())
        service = makeService(client: client, userSessionManager: userSessionManager)
    }
    
    private func loginError() async -> AuthenticationServiceError? {
        if case .failure(let error) = await service.login(customLogin: "jwt", homeserver: "select.test") {
            return error
        }
        return nil
    }
    
    private func makeService(client: ClientSDKMock = ClientSDKMock(.init()), userSessionManager: UserSessionManagerMock = UserSessionManagerMock(.init())) -> AuthenticationService {
        AuthenticationService(userSessionManager: userSessionManager,
                              encryptionKeyProvider: EncryptionKeyProvider(),
                              classicAppManager: nil,
                              clientFactory: ClientFactoryMock(.init(homeserverClients: ["select.test": client])),
                              appSettings: .volatile(),
                              appHooks: AppHooks(),
                              targetContext: .mock)
    }
}
