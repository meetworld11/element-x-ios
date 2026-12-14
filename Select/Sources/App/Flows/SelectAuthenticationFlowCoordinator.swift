//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import SwiftUI

/// Signs in by a WhatsApp code: phone number → code → Matrix session by JWT, or registration for a new number.
///
/// No Matrix session exists until the backend issues a JWT.
final class SelectAuthenticationFlowCoordinator: AuthenticationFlowCoordinatorProtocol {
    private let navigationStackCoordinator: NavigationStackCoordinator
    private let apiClient: SelectAPIClientProtocol
    private let sessionLoginService: SelectSessionLoginServiceProtocol
    private let links: SelectLinks
    private var cancellables = Set<AnyCancellable>()
    
    private let actionsSubject: PassthroughSubject<AuthenticationFlowCoordinatorAction, Never> = .init()
    var actionsPublisher: AnyPublisher<AuthenticationFlowCoordinatorAction, Never> {
        actionsSubject.eraseToAnyPublisher()
    }
    
    init(navigationStackCoordinator: NavigationStackCoordinator,
         apiClient: SelectAPIClientProtocol,
         sessionLoginService: SelectSessionLoginServiceProtocol,
         links: SelectLinks) {
        self.navigationStackCoordinator = navigationStackCoordinator
        self.apiClient = apiClient
        self.sessionLoginService = sessionLoginService
        self.links = links
    }
    
    func start(animated: Bool) {
        showPhoneLoginScreen()
    }
    
    func handleAppRoute(_ appRoute: AppRoute, animated: Bool) {
        MXLog.info("Select sign-in has no app routes, ignoring \(appRoute).")
    }
    
    func clearRoute(animated: Bool) {
        navigationStackCoordinator.popToRoot(animated: animated)
    }
    
    func handleOAuthCallbackURL(_ url: URL) {
        MXLog.error("Select doesn't sign in with OAuth, ignoring the callback.")
    }
    
    // MARK: - Private
    
    private func showPhoneLoginScreen() {
        let coordinator = SelectPhoneLoginScreenCoordinator(parameters: .init(apiClient: apiClient, termsURL: links.terms))
        coordinator.actionsPublisher.sink { [weak self] action in
            switch action {
            case .codeSent(let phoneNumber, let challenge):
                self?.showOTPScreen(phoneNumber: phoneNumber, challenge: challenge)
            }
        }
        .store(in: &cancellables)
        navigationStackCoordinator.setRootCoordinator(coordinator)
    }
    
    private func showOTPScreen(phoneNumber: SelectPhoneNumber, challenge: SelectOTPChallenge) {
        let coordinator = SelectOTPScreenCoordinator(parameters: .init(phoneNumber: phoneNumber,
                                                                       challenge: challenge,
                                                                       apiClient: apiClient,
                                                                       sessionLoginService: sessionLoginService))
        coordinator.actionsPublisher.sink { [weak self] action in
            guard let self else { return }
            switch action {
            case .signedIn(let userSession):
                actionsSubject.send(.signInComplete(userSession: userSession))
            case .register:
                // Registration screens arrive in the next step of P4.1.
                MXLog.info("Registration isn't available yet.")
            case .accountBlocked:
                showAccountBlockedScreen()
            case .back:
                navigationStackCoordinator.pop()
            }
        }
        .store(in: &cancellables)
        navigationStackCoordinator.push(coordinator)
    }
    
    private func showAccountBlockedScreen() {
        let coordinator = SelectAccountBlockedScreenCoordinator(links: links)
        coordinator.actionsPublisher.sink { [weak self] action in
            switch action {
            case .signOut:
                self?.navigationStackCoordinator.popToRoot()
            }
        }
        .store(in: &cancellables)
        navigationStackCoordinator.push(coordinator)
    }
}
