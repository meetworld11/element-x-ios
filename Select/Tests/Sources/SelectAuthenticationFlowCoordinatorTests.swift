//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import MatrixRustSDKMocks
import Testing

struct SelectAuthenticationFlowCoordinatorTests {
    private var navigationStackCoordinator: NavigationStackCoordinator!
    private var flowCoordinator: SelectAuthenticationFlowCoordinator!
    
    @Test("A known number goes from the phone screen to the code and signs in")
    mutating func signIn() async throws {
        setupFlowCoordinator()
        flowCoordinator.start()
        let phoneScreen = try #require(navigationStackCoordinator.rootCoordinator as? SelectPhoneLoginScreenCoordinator)
        #expect(navigationStackCoordinator.stackCoordinators.isEmpty)
        
        let deferredPush = deferFulfillment(navigationStackCoordinator.observe(\.stackCoordinators.count)) { $0 == 1 }
        phoneScreen.viewModel.context.nationalNumber = "9161234567"
        phoneScreen.viewModel.context.send(viewAction: .requestCode)
        try await deferredPush.fulfill()
        
        let codeScreen = try #require(navigationStackCoordinator.stackCoordinators.first as? SelectOTPScreenCoordinator)
        let deferredSignIn = deferFulfillment(flowCoordinator.actionsPublisher) { action in
            if case .signInComplete = action {
                true
            } else {
                false
            }
        }
        codeScreen.viewModel.context.code = "000000"
        codeScreen.viewModel.context.send(viewAction: .codeChanged)
        try await deferredSignIn.fulfill()
    }
    
    @Test("Clearing the route goes back to the phone screen")
    mutating func clearRoute() async throws {
        setupFlowCoordinator()
        flowCoordinator.start()
        let phoneScreen = try #require(navigationStackCoordinator.rootCoordinator as? SelectPhoneLoginScreenCoordinator)
        let deferredPush = deferFulfillment(navigationStackCoordinator.observe(\.stackCoordinators.count)) { $0 == 1 }
        phoneScreen.viewModel.context.nationalNumber = "9161234567"
        phoneScreen.viewModel.context.send(viewAction: .requestCode)
        try await deferredPush.fulfill()
        
        flowCoordinator.clearRoute(animated: false)
        flowCoordinator.handleAppRoute(.roomList, animated: false)
        flowCoordinator.handleOAuthCallbackURL(.homeDirectory)
        
        #expect(navigationStackCoordinator.stackCoordinators.isEmpty)
        #expect(navigationStackCoordinator.rootCoordinator is SelectPhoneLoginScreenCoordinator)
    }
    
    // MARK: - Helpers
    
    private mutating func setupFlowCoordinator() {
        let client = ClientSDKMock(.init(serverName: "select.test", homeserverURL: "https://matrix.select.test", userID: "@alice:select.test"))
        let authenticationService = AuthenticationService(userSessionManager: UserSessionManagerMock(.init()),
                                                          encryptionKeyProvider: EncryptionKeyProvider(),
                                                          classicAppManager: nil,
                                                          clientFactory: ClientFactoryMock(.init(homeserverClients: ["select.test": client])),
                                                          appSettings: .volatile(),
                                                          appHooks: AppHooks(),
                                                          targetContext: .mock)
        navigationStackCoordinator = NavigationStackCoordinator()
        flowCoordinator = SelectAuthenticationFlowCoordinator(navigationStackCoordinator: navigationStackCoordinator,
                                                              apiClient: SelectAPIClientMock(.existingUser),
                                                              sessionLoginService: SelectSessionLoginService(authenticationService: authenticationService,
                                                                                                             serverName: "select.test"),
                                                              termsURL: .homeDirectory)
    }
}
