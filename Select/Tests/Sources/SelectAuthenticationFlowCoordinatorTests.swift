//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Foundation
import MatrixRustSDKMocks
import Testing

struct SelectAuthenticationFlowCoordinatorTests {
    private var navigationStackCoordinator: NavigationStackCoordinator!
    private var flowCoordinator: SelectAuthenticationFlowCoordinator!
    private var registrationStore: SelectInMemoryRegistrationStore!
    private var pendingAvatar: SelectPendingAvatar!
    private let pendingContactsAccess = SelectPendingContactsAccess(suiteName: "select.flow.tests.contacts-access.\(UUID().uuidString)")
    private let roleCache = SelectRoleCache(suiteName: "select.flow.tests.roles.\(UUID().uuidString)")
    private var client: ClientSDKMock!
    
    @Test("A known number goes from the phone screen to the code and signs in, without «Доступ к контактам» left from a registration")
    mutating func signIn() async throws {
        setupFlowCoordinator()
        pendingContactsAccess.setPending(true, for: "@alice:select.test")
        flowCoordinator.start()
        #expect(navigationStackCoordinator.stackCoordinators.isEmpty)
        try await requestCode()
        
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
        #expect(!pendingContactsAccess.isPending(for: "@alice:select.test"))
    }
    
    @Test("A blocked account shows its screen; signing out goes back to the phone screen")
    mutating func accountBlocked() async throws {
        setupFlowCoordinator(apiClient: SelectAPIClientMock(.blocked))
        flowCoordinator.start()
        try await requestCode()
        let codeScreen = try #require(navigationStackCoordinator.stackCoordinators.first as? SelectOTPScreenCoordinator)
        
        let deferredBlocked = deferFulfillment(navigationStackCoordinator.observe(\.stackCoordinators.count)) { $0 == 2 }
        codeScreen.viewModel.context.code = "000000"
        codeScreen.viewModel.context.send(viewAction: .codeChanged)
        try await deferredBlocked.fulfill()
        
        let blockedScreen = try #require(navigationStackCoordinator.stackCoordinators.last as? SelectAccountBlockedScreenCoordinator)
        blockedScreen.signOut()
        #expect(navigationStackCoordinator.stackCoordinators.isEmpty)
    }
    
    @Test("A new number registers: role, profile, then the Matrix login; the draft is dropped, the photo and «Доступ к контактам» wait")
    mutating func register() async throws {
        let apiClient = SelectAPIClientMock(.newUser)
        let profile = SelectContract.response(SelectProfile.self, of: .profile)
        apiClient.profileUserIDReturnValue = .success(SelectProfile(userID: profile.userID, phone: profile.phone, nick: profile.nick, cityID: profile.cityID,
                                                                    role: .superuser, status: profile.status, canMessage: profile.canMessage))
        setupFlowCoordinator(apiClient: apiClient)
        #expect(roleCache.role(for: "@alice:select.test") == nil)
        #expect(!pendingContactsAccess.isPending(for: "@alice:select.test"))
        flowCoordinator.start()
        try await requestCode()
        let codeScreen = try #require(navigationStackCoordinator.stackCoordinators.first as? SelectOTPScreenCoordinator)
        
        var deferredPush = deferFulfillment(navigationStackCoordinator.observe(\.stackCoordinators.count)) { $0 == 2 }
        codeScreen.viewModel.context.code = "000000"
        codeScreen.viewModel.context.send(viewAction: .codeChanged)
        try await deferredPush.fulfill()
        #expect(registrationStore.draft?.phone == "+79161234567")
        #expect(!client.customLoginWithJwtJwtInitialDeviceNameDeviceIdCalled, "No Matrix login before the registration completes")
        
        let roleScreen = try #require(navigationStackCoordinator.stackCoordinators.last as? SelectRoleScreenCoordinator)
        deferredPush = deferFulfillment(navigationStackCoordinator.observe(\.stackCoordinators.count)) { $0 == 3 }
        roleScreen.viewModel.context.role = .admin
        roleScreen.viewModel.context.send(viewAction: .continue)
        try await deferredPush.fulfill()
        #expect(registrationStore.draft?.role == .admin)
        
        let profileScreen = try #require(navigationStackCoordinator.stackCoordinators.last as? SelectRegistrationProfileScreenCoordinator)
        let context = profileScreen.viewModel.context
        try await deferFulfillment(context.observe(\.viewState.cities)) { !$0.isEmpty }.fulfill()
        context.displayName = "Анна"
        context.nick = "anna_k"
        context.cityID = "moscow"
        context.birthDate = SelectCalendarDate(year: 1999, month: 4, day: 12)
        context.avatar = Data([1])
        context.acceptsTerms = true
        context.acceptsPersonalData = true
        
        let deferredSignIn = deferFulfillment(flowCoordinator.actionsPublisher) { action in
            if case .signInComplete = action {
                true
            } else {
                false
            }
        }
        context.send(viewAction: .continue)
        try await deferredSignIn.fulfill()
        
        #expect(client.customLoginWithJwtJwtInitialDeviceNameDeviceIdCalled)
        #expect(registrationStore.draft == nil)
        #expect(pendingAvatar.isPending)
        #expect(pendingContactsAccess.isPending(for: "@alice:select.test"))
        #expect(roleCache.role(for: "@alice:select.test") == .superuser, "The tabs start with the backend's role")
    }
    
    @Test("After a restart an unfinished registration opens at «Кто вы?» with its role")
    mutating func resumeRegistration() throws {
        setupFlowCoordinator(draft: SelectRegistrationDraft(phone: "+79161234567",
                                                            token: SelectRegistrationToken(registrationToken: "rt", expiresAt: .distantFuture),
                                                            role: .manager))
        
        flowCoordinator.start()
        
        let roleScreen = try #require(navigationStackCoordinator.stackCoordinators.last as? SelectRoleScreenCoordinator)
        #expect(roleScreen.viewModel.context.role == .manager)
    }
    
    @Test("An expired registration starts over at the phone screen")
    mutating func expiredRegistration() {
        setupFlowCoordinator(draft: SelectRegistrationDraft(phone: "+79161234567",
                                                            token: SelectRegistrationToken(registrationToken: "rt", expiresAt: .distantPast)))
        
        flowCoordinator.start()
        
        #expect(navigationStackCoordinator.stackCoordinators.isEmpty)
        #expect(registrationStore.draft == nil)
    }
    
    @Test("Clearing the route goes back to the phone screen")
    mutating func clearRoute() async throws {
        setupFlowCoordinator()
        flowCoordinator.start()
        try await requestCode()
        
        flowCoordinator.clearRoute(animated: false)
        flowCoordinator.handleAppRoute(.roomList, animated: false)
        flowCoordinator.handleOAuthCallbackURL(.homeDirectory)
        
        #expect(navigationStackCoordinator.stackCoordinators.isEmpty)
        #expect(navigationStackCoordinator.rootCoordinator is SelectPhoneLoginScreenCoordinator)
    }
    
    // MARK: - Helpers
    
    private func requestCode() async throws {
        let phoneScreen = try #require(navigationStackCoordinator.rootCoordinator as? SelectPhoneLoginScreenCoordinator)
        let deferredPush = deferFulfillment(navigationStackCoordinator.observe(\.stackCoordinators.count)) { $0 == 1 }
        phoneScreen.viewModel.context.nationalNumber = "9161234567"
        phoneScreen.viewModel.context.send(viewAction: .requestCode)
        try await deferredPush.fulfill()
    }
    
    private mutating func setupFlowCoordinator(apiClient: SelectAPIClientMock = SelectAPIClientMock(.existingUser), draft: SelectRegistrationDraft? = nil) {
        client = ClientSDKMock(.init(serverName: "select.test", homeserverURL: "https://matrix.select.test", userID: "@alice:select.test"))
        let userSessionManager = UserSessionManagerMock(.init())
        let userSession = UserSessionMock(.init(clientProxy: ClientProxyMock(.init(userID: "@alice:select.test"))))
        userSessionManager.userSessionForSessionDirectoriesPassphraseReturnValue = .success(userSession)
        let authenticationService = AuthenticationService(userSessionManager: userSessionManager,
                                                          encryptionKeyProvider: EncryptionKeyProvider(),
                                                          classicAppManager: nil,
                                                          clientFactory: ClientFactoryMock(.init(homeserverClients: ["select.test": client])),
                                                          appSettings: .volatile(),
                                                          appHooks: AppHooks(),
                                                          targetContext: .mock)
        pendingContactsAccess.removeAll()
        roleCache.removeAll()
        navigationStackCoordinator = NavigationStackCoordinator()
        registrationStore = SelectInMemoryRegistrationStore(draft: draft)
        pendingAvatar = SelectPendingAvatar(fileURL: .temporaryDirectory.appending(path: UUID().uuidString))
        flowCoordinator = SelectAuthenticationFlowCoordinator(navigationStackCoordinator: navigationStackCoordinator,
                                                              apiClientFactory: .mock(apiClient),
                                                              sessionLoginService: SelectSessionLoginService(authenticationService: authenticationService,
                                                                                                             serverName: "select.test"),
                                                              registrationStore: registrationStore,
                                                              pendingAvatar: pendingAvatar,
                                                              pendingContactsAccess: pendingContactsAccess,
                                                              roleCache: roleCache,
                                                              links: SelectLinks(serverName: "select.test"))
    }
}
