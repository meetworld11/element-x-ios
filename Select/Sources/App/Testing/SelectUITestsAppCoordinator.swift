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
        
        SelectHooks.register(on: appHooks, dependencies: .init(runtime: runtime,
                                                               serverName: "select.test",
                                                               apiClientFactory: .mock(SelectAPIClientMock(.existingUser))))
        appSettings = appHooks.appSettingsHook.configure(.volatile())
        
        windowManager.delegate = self
    }
    
    func start() {
        switch scenario {
        case .restoreSession:
            startRestoreSession()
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
        fatalError("Not implemented.")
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
        let mockFactory = SelectMockFactory(appHooks: appHooks, appSettings: appSettings)
        let userSession = mockFactory.makeUserSession(userID: "@alice:select.test")
        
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
