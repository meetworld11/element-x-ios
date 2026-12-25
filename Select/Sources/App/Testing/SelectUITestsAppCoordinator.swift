//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import SwiftUI

/// The app root for Select UI tests: the real upstream `RootFlowCoordinator` on mocks, with the Select hooks.
///
/// Scenarios go through the real hook call sites (`RootFlowHook`, `.screenOverridable()`), unlike the upstream
/// `UITestsAppCoordinator`, which builds screens directly and never registers Select.
final class SelectUITestsAppCoordinator: AppCoordinatorProtocol, SecureWindowManagerDelegate {
    let windowManager: SecureWindowManagerProtocol
    
    private let scenario: SelectUITestsScenario
    private let appHooks = AppHooks()
    private let appSettings: AppSettings
    private let analytics = AnalyticsServiceMock(.init())
    private let userIndicatorController = UserIndicatorController()
    private let navigationRootCoordinator = NavigationRootCoordinator()
    private let runtime = SelectRuntime()
    private let roleCache = SelectRoleCache(suiteName: "io.select.uitests.roles")
    private let pendingContactsAccess = SelectPendingContactsAccess(suiteName: "io.select.uitests.contacts-access")
    /// The platform role of `tabsByRole`, from `SELECT_UI_TESTS_ROLE`.
    private let role = ProcessInfo.processInfo.environment["SELECT_UI_TESTS_ROLE"].flatMap(SelectPlatformRole.init(rawValue:)) ?? .model
    
    // periphery:ignore - retaining purpose
    private var retainedState: [Any] = []
    
    init(scenario: SelectUITestsScenario, appDelegate: AppDelegate) {
        self.scenario = scenario
        windowManager = WindowManager(appDelegate: appDelegate)
        // Mirrors UITestsAppCoordinator.init: no animations, test logging, volatile settings.
        UIView.setAnimationsEnabled(false)
        MXLog.configure(currentTarget: "select-uitests")
        // The test host never calls setUp(), so the root applies the theme itself.
        SelectTheme.apply()
        
        // Every scenario starts without Select state from an earlier run; the session's role goes in before it starts.
        UserDefaults.standard.removePersistentDomain(forName: SelectChatListModel.suiteName)
        UserDefaults.standard.removePersistentDomain(forName: SelectCitiesModel.suiteName)
        pendingContactsAccess.removeAll()
        roleCache.removeAll()
        roleCache.setRole(role, for: SelectMockFactory.userID)
        SelectHooks.register(on: appHooks, dependencies: .init(runtime: runtime,
                                                               serverName: "select.test",
                                                               apiClientFactory: .mock(Self.makeAPIClient(for: scenario)),
                                                               registrationStore: Self.makeRegistrationStore(for: scenario),
                                                               pendingContactsAccess: pendingContactsAccess,
                                                               contactsStore: SelectFixedContactsStore(access: Self.contactsAccess),
                                                               roleCache: roleCache))
        appSettings = appHooks.appSettingsHook.configure(.volatile())
        
        windowManager.delegate = self
    }
    
    func start() {
        switch scenario {
        case .restoreSession, .tabsByRole, .swipeActions, .newChatContacts, .composerNoPollsLocation, .recoveryGateDeepLink, .dmMessageMenu, .writePrivately, .strangerFirstMessage, .dmNoLeave, .messagingBasics,
             .citySelection, .openGroupJoinLeave, .closedGroupKnock, .createGroup, .assignModerator, .superuserManagement, .superuserModeration,
             .reportMessage, .profileView, .whoCanDmMe, .deleteAccount, .logout, .callEntry:
            startRestoreSession()
        case .loginExisting, .otpErrors, .registrationUnder18, .registrationResume, .onboardingAfterLogin, .registrationModel, .encryptionResetByCode:
            startAuthentication()
        case .loginBlocked:
            startAuthentication(endingRestoredSession: true)
        }
    }
    
    func toPresentable() -> AnyView {
        AnyView(navigationRootCoordinator.toPresentable()
            .environment(\.analyticsService, analytics))
    }
    
    func windowManagerDidConfigureWindows(_ windowManager: SecureWindowManagerProtocol) {
        userIndicatorController.window = windowManager.overlayWindow
    }
    
    func handleDeepLink(_ url: URL, isExternalURL: Bool, windowType: SecondaryWindowType?) -> Bool {
        // Links in the screens (terms, support) open nothing in the UI tests.
        false
    }
    
    func handleAppRoute(_ appRoute: AppRoute, windowType: SecondaryWindowType?) {
        fatalError("Not implemented.")
    }
    
    func handlePotentialPhishingAttempt(url: URL, openURLAction: @escaping (URL) -> Void) -> Bool {
        fatalError("Not implemented.")
    }
    
    func handleUserActivity(_ userActivity: NSUserActivity) {
        fatalError("Not implemented.")
    }
    
    // MARK: - Scenarios
    
    /// Starts with no live session, then restores one the way `UserSessionManager` does at launch.
    private func startRestoreSession() {
        var mockFactory = SelectMockFactory(appHooks: appHooks, appSettings: appSettings)
        // A new account without a recovery key opens a room from a push.
        mockFactory.recoveryState = scenario == .recoveryGateDeepLink ? .disabled : .enabled
        let userSession = mockFactory.makeUserSession(userID: SelectMockFactory.userID)
        
        let callbacks = PassthroughSubject<UserSessionManagerCallback, Never>()
        let userSessionManager = UserSessionManagerMock(.init(callbacksPublisher: callbacks.eraseToAnyPublisher()))
        userSessionManager.sessionForClosure = { userID in
            userSessionManager.sessionsPublisher.value.first { $0.clientProxy.userID == userID }
        }
        
        let flowCoordinator = makeRootFlowCoordinator(userSessionManager: userSessionManager, mockFactory: mockFactory)
        retainedState.append(flowCoordinator)
        
        userSessionManager.activeSession = userSession
        userSessionManager.sessionsPublisher = .init([userSession])
        userSessionManager.userIDs = [userSession.clientProxy.userID]
        callbacks.send(.didRestoreSession(userID: userSession.clientProxy.userID))
        // Signing out removes the account, as the real manager does, and leads back to signing in.
        userSessionManager.logoutUserIDClosure = { userID in
            userSessionManager.activeSession = nil
            userSessionManager.sessionsPublisher = .init([])
            userSessionManager.userIDs = []
            callbacks.send(.didRemoveAccount(userID: userID, error: nil))
        }
        
        switch scenario {
        case .recoveryGateDeepLink:
            flowCoordinator.handleAppRoute(.room(roomID: "1", via: []), animated: false)
        case .dmMessageMenu, .dmNoLeave:
            if let clientProxy = userSession.clientProxy as? ClientProxyMock {
                let directChat = SelectTimelineFixtures.directChat(id: "dm", ownUserID: SelectMockFactory.userID)
                clientProxy.roomForIdentifierClosure = { _ in .joined(directChat) }
            }
            flowCoordinator.handleAppRoute(.room(roomID: "dm", via: []), animated: false)
        case .citySelection, .openGroupJoinLeave, .closedGroupKnock, .createGroup, .assignModerator:
            if let clientProxy = userSession.clientProxy as? ClientProxyMock {
                SelectGroupFixtures.install(on: clientProxy, ownUserID: SelectMockFactory.userID, ownPowerLevel: scenario == .assignModerator ? 100 : 0,
                                            knocked: Self.groupRequests, joined: SelectRoomIDSet())
            }
        case .reportMessage:
            if let clientProxy = userSession.clientProxy as? ClientProxyMock {
                let directChat = SelectTimelineFixtures.directChat(id: "dm", ownUserID: SelectMockFactory.userID)
                clientProxy.roomForIdentifierClosure = { _ in .joined(directChat) }
            }
            flowCoordinator.handleAppRoute(.room(roomID: "dm", via: []), animated: false)
        case .callEntry:
            if let clientProxy = userSession.clientProxy as? ClientProxyMock {
                let group = SelectTimelineFixtures.group(id: "group", ownUserID: SelectMockFactory.userID)
                clientProxy.roomForIdentifierClosure = { _ in .joined(group) }
            }
            // The requested call is the ongoing one at once, without a call screen.
            if let callService = userSession.elementCallService as? ElementCallServiceMock {
                callService.requestCallRoomProxyIsVoiceCallClosure = { [weak callService] room, _ in callService?.ongoingCallChanged(roomID: room.id) }
            }
            flowCoordinator.handleAppRoute(.room(roomID: "group", via: []), animated: false)
        case .profileView:
            if let clientProxy = userSession.clientProxy as? ClientProxyMock {
                let group = SelectTimelineFixtures.group(id: "group", ownUserID: SelectMockFactory.userID)
                clientProxy.ignoreUserReturnValue = .success(())
                clientProxy.roomForIdentifierClosure = { _ in .joined(group) }
            }
            flowCoordinator.handleAppRoute(.room(roomID: "group", via: []), animated: false)
        case .messagingBasics:
            if let clientProxy = userSession.clientProxy as? ClientProxyMock {
                let directChat = SelectTimelineFixtures.directChat(id: "dm", ownUserID: SelectMockFactory.userID)
                let group = SelectTimelineFixtures.group(id: "group", ownUserID: SelectMockFactory.userID)
                clientProxy.roomForIdentifierClosure = { $0 == "dm" ? .joined(directChat) : .joined(group) }
            }
            flowCoordinator.handleAppRoute(.room(roomID: "dm", via: []), animated: false)
        case .writePrivately:
            if let clientProxy = userSession.clientProxy as? ClientProxyMock {
                let group = SelectTimelineFixtures.group(id: "group", ownUserID: SelectMockFactory.userID)
                let directChat = SelectTimelineFixtures.directChat(id: "dm", ownUserID: SelectMockFactory.userID, name: "Ольга Соколова")
                clientProxy.roomForIdentifierClosure = { $0 == "dm" ? .joined(directChat) : .joined(group) }
                clientProxy.directRoomForUserIDClosure = { $0 == SelectTimelineFixtures.olgaID ? .success("dm") : .success(nil) }
            }
            flowCoordinator.handleAppRoute(.room(roomID: "group", via: []), animated: false)
        case .strangerFirstMessage:
            if let clientProxy = userSession.clientProxy as? ClientProxyMock {
                let invite = SelectTimelineFixtures.directChatInvite(id: "dm")
                let directChat = SelectTimelineFixtures.directChat(id: "dm", ownUserID: SelectMockFactory.userID)
                let joins = JoinCounter()
                clientProxy.roomPreviewForIdentifierViaReturnValue = .success(RoomPreviewProxyMock.inviteDM(roomID: "dm"))
                clientProxy.joinRoomViaClosure = { _, _ in
                    await joins.increment()
                    return .success(())
                }
                clientProxy.joinRoomAliasClosure = { _ in
                    await joins.increment()
                    return .success(())
                }
                clientProxy.roomForIdentifierClosure = { _ in await joins.count > 0 ? .joined(directChat) : .invited(invite) }
            }
            // Like a push or a tap in the list: the route of the invited direct chat.
            flowCoordinator.handleAppRoute(.room(roomID: "dm", via: []), animated: false)
        case .newChatContacts:
            letCreateDirectChat(in: userSession)
        case .superuserModeration:
            // The people of the contract examples.
            name(["@uaaaaaaaaaaaaaaaaaaaa:select.test": "Анна Смирнова",
                  "@ubbbbbbbbbbbbbbbbbbbb:select.test": "Виталий Зуев",
                  "@udddddddddddddddddddd:select.test": "Максим Громов"], in: userSession)
        case .whoCanDmMe:
            // Two blocked people with Russian names, as in the preview, not the mock's English «Some user».
            name(["@vitaly:select.test": "Виталий Зуев", "@maxim:select.test": "Максим Громов"], in: userSession, blocked: true)
        default:
            break
        }
    }
    
    /// No chat with Елена until «Написать» creates it.
    private func letCreateDirectChat(in userSession: UserSessionProtocol) {
        guard let clientProxy = userSession.clientProxy as? ClientProxyMock else { return }
        let directChat = SelectTimelineFixtures.directChat(id: "dm", ownUserID: SelectMockFactory.userID, name: "Елена")
        clientProxy.directRoomForUserIDReturnValue = .success(nil)
        clientProxy.createRoomReturnValue = .success("dm")
        clientProxy.roomForIdentifierClosure = { $0 == "dm" ? .joined(directChat) : nil }
    }
    
    /// Gives the session's profiles these names; `blocked` makes their owners the blocked users.
    private func name(_ names: [String: String], in userSession: UserSessionProtocol, blocked: Bool = false) {
        guard let clientProxy = userSession.clientProxy as? ClientProxyMock else { return }
        clientProxy.profileForClosure = { .success(UserProfile(userID: $0, displayName: names[$0])) }
        if blocked {
            clientProxy.ignoredUsersPublisher = .init(names.keys.sorted())
        }
    }
    
    /// Starts signed out on the Select sign-in; a JWT login adds the populated mock session.
    ///
    /// With `endingRestoredSession` the session is restored first and then logged out by the server.
    private func startAuthentication(endingRestoredSession: Bool = false) {
        var mockFactory = SelectMockFactory(appHooks: appHooks, appSettings: appSettings)
        // A new account has no recovery key yet.
        mockFactory.recoveryState = scenario == .registrationModel ? .disabled : .enabled
        let userSession = mockFactory.makeUserSession(userID: SelectMockFactory.userID, needsOnboarding: [.onboardingAfterLogin, .encryptionResetByCode].contains(scenario))
        
        let callbacks = PassthroughSubject<UserSessionManagerCallback, Never>()
        let userSessionManager = UserSessionManagerMock(.init(callbacksPublisher: callbacks.eraseToAnyPublisher()))
        // The login hands over this session, so what the flow records for the user is found later.
        userSessionManager.userSessionForSessionDirectoriesPassphraseReturnValue = .success(userSession)
        userSessionManager.sessionForClosure = { userID in
            userSessionManager.sessionsPublisher.value.first { $0.clientProxy.userID == userID }
        }
        // The signed in session is a bare mock, use the populated one instead.
        userSessionManager.addNewSessionClosure = { _ in
            userSessionManager.activeSession = userSession
            userSessionManager.sessionsPublisher = .init([userSession])
            userSessionManager.userIDs = [userSession.clientProxy.userID]
        }
        
        let flowCoordinator = makeRootFlowCoordinator(userSessionManager: userSessionManager, mockFactory: mockFactory)
        retainedState.append(flowCoordinator)
        
        guard endingRestoredSession else {
            flowCoordinator.handleAppRoute(.authentication, animated: false)
            return
        }
        userSessionManager.addNewSessionClosure?(userSession)
        callbacks.send(.didRestoreSession(userID: userSession.clientProxy.userID))
        Task {
            let details = await UserSessionDetails(remoteLogoutClientProxy: userSession.clientProxy)
            userSessionManager.activeSession = nil
            userSessionManager.sessionsPublisher = .init([])
            userSessionManager.userIDs = []
            callbacks.send(.didRemoveAccount(userID: userSession.clientProxy.userID, error: .remoteLogout(details)))
        }
    }
    
    /// The backend of a scenario. `otpErrors`: a number ending in 0000 has no WhatsApp; codes `111111` are wrong
    /// and `999999` hit the attempts limit.
    /// The groups asked for in a scenario: the backend and the rooms see the same requests.
    private static let groupRequests = SelectRoomIDSet()
    
    private static func makeAPIClient(for scenario: SelectUITestsScenario) -> SelectAPIClientMock {
        let apiClient = SelectAPIClientMock(.existingUser)
        if let role = ProcessInfo.processInfo.environment["SELECT_UI_TESTS_ROLE"].flatMap(SelectPlatformRole.init(rawValue:)) {
            let profile = SelectContract.response(SelectProfile.self, of: .profile)
            apiClient.profileUserIDReturnValue = .success(SelectProfile(userID: profile.userID, phone: profile.phone, nick: profile.nick,
                                                                        cityID: profile.cityID, role: role, status: profile.status,
                                                                        canMessage: profile.canMessage))
        }
        switch scenario {
        case .restoreSession, .loginExisting, .registrationResume, .onboardingAfterLogin, .encryptionResetByCode, .tabsByRole, .swipeActions,
             .composerNoPollsLocation, .recoveryGateDeepLink, .dmMessageMenu, .writePrivately, .strangerFirstMessage, .dmNoLeave, .messagingBasics,
             .superuserManagement, .reportMessage, .whoCanDmMe, .deleteAccount, .logout, .callEntry:
            break
        case .profileView:
            apiClient.profileUserIDClosure = { userID in
                .success(SelectProfile(userID: userID, phone: "+79165550127", nick: "olga_sokol", cityID: "moscow",
                                       role: .admin, status: .active, canMessage: false))
            }
        case .superuserModeration:
            apiClient.adminCreateCityIdNameVisibleClosure = { id, name, visible in .success(SelectAdminCity(id: id, name: name, groupCount: 0, visible: visible)) }
        case .citySelection, .openGroupJoinLeave, .closedGroupKnock, .createGroup, .assignModerator:
            SelectGroupFixtures.install(on: apiClient, knocked: groupRequests)
            apiClient.myGroupsReturnValue = .success([SelectGroupFixtures.joinedGroup])
            apiClient.setMyCitiesClosure = { .success($0) }
            apiClient.createGroupClosure = { _ in
                .success(SelectCreatedGroup(groupID: SelectGroupFixtures.joinedGroup.groupID, roomID: SelectGroupFixtures.joinedGroup.roomID))
            }
        case .newChatContacts:
            // Елена from the fixed address book is on Select.
            let configuration = SelectContract.response(SelectContactsConfiguration.self, of: .contactsConfiguration)
            let elena = SelectContactsService.hash("+79161112233", pepper: configuration.pepper)
            apiClient.matchContactsPepperVersionHashesClosure = { _, hashes in
                .success(hashes.contains(elena) ? [SelectContactMatch(hash: elena, userID: "@elena:select.test")] : [])
            }
        case .registrationUnder18, .registrationModel:
            apiClient.verifyOTPRequestIDCodeReturnValue = .success(SelectContract.response(of: .verifyOTP, example: "newUser"))
        case .loginBlocked:
            apiClient.verifyOTPRequestIDCodeClosure = { _, code in
                switch code {
                case "333333": .failure(SelectContract.error(of: .verifyOTP, status: 403, example: "blocked"))
                default: .success(.login(SelectLoginToken(jwt: SelectMockFactory.lockedJWT, expiresIn: 60)))
                }
            }
        case .otpErrors:
            let challenge = SelectContract.response(SelectOTPChallenge.self, of: .requestOTP, status: 202)
            apiClient.requestOTPPhoneClosure = { phone in
                .success(SelectOTPChallenge(requestID: phone, resendAfter: challenge.resendAfter))
            }
            apiClient.otpStatusRequestIDClosure = { requestID in
                .success(requestID.hasSuffix("0000") ? .notOnWhatsApp : .delivered)
            }
            apiClient.verifyOTPRequestIDCodeClosure = { _, code in
                switch code {
                case "111111": .failure(SelectContract.error(of: .verifyOTP, status: 400, example: "invalidCode"))
                case "999999": .failure(SelectContract.error(of: .verifyOTP, status: 429, example: "otpRateLimited"))
                default: .success(SelectContract.response(of: .verifyOTP, example: "existingUser"))
                }
            }
        }
        return apiClient
    }
    
    /// The address book access of `newChatContacts`, from `SELECT_UI_TESTS_CONTACTS`.
    private static var contactsAccess: SelectContactsAccess {
        ProcessInfo.processInfo.environment["SELECT_UI_TESTS_CONTACTS"] == "denied" ? .denied : .notDetermined
    }
    
    /// The unfinished registration a scenario starts with; registration drafts never touch the keychain in UI tests.
    private static func makeRegistrationStore(for scenario: SelectUITestsScenario) -> SelectRegistrationStoreProtocol {
        guard scenario == .registrationResume else { return SelectInMemoryRegistrationStore() }
        return SelectInMemoryRegistrationStore(draft: .init(phone: "+79161234567",
                                                            // Not the contract example: its expiry is a fixed date.
                                                            token: SelectRegistrationToken(registrationToken: "rt", expiresAt: .distantFuture),
                                                            role: .manager))
    }
    
    private func makeRootFlowCoordinator(userSessionManager: UserSessionManagerMock, mockFactory: SelectMockFactory) -> RootFlowCoordinator {
        let appMediator = AppMediatorMock(.init())
        appMediator.windowManager = windowManager
        
        return RootFlowCoordinator(navigationRootCoordinator: navigationRootCoordinator,
                                   userSessionManager: userSessionManager,
                                   elementCallManager: ElementCallManagerMock(.init()),
                                   sessionVerificationManager: SessionVerificationManagerMock(.init()),
                                   appLockService: AppLockService(keychainController: KeychainControllerMock(), appSettings: appSettings),
                                   bugReportService: BugReportServiceMock(.init()),
                                   appMediator: appMediator,
                                   appSettings: appSettings,
                                   appHooks: appHooks,
                                   analyticsService: analytics,
                                   userIndicatorController: UserIndicatorControllerMock(),
                                   targetContext: .mock,
                                   authenticationServiceFactory: mockFactory.makeAuthenticationServiceFactory(userSessionManager: userSessionManager))
    }
}

/// How many times the app joined a room in a scenario.
private actor JoinCounter {
    private(set) var count = 0
    
    func increment() {
        count += 1
    }
}
