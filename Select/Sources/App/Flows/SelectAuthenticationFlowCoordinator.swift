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
    private let apiClientFactory: SelectAPIClientFactory
    private let apiClient: SelectAPIClientProtocol
    private let sessionLoginService: SelectSessionLoginServiceProtocol
    private let registrationStore: SelectRegistrationStoreProtocol
    private let pendingAvatar: SelectPendingAvatar
    private let pendingContactsAccess: SelectPendingContactsAccess
    private let roleCache: SelectRoleCache
    private let links: SelectLinks
    private var cancellables = Set<AnyCancellable>()
    
    private let actionsSubject: PassthroughSubject<AuthenticationFlowCoordinatorAction, Never> = .init()
    var actionsPublisher: AnyPublisher<AuthenticationFlowCoordinatorAction, Never> {
        actionsSubject.eraseToAnyPublisher()
    }
    
    init(navigationStackCoordinator: NavigationStackCoordinator,
         apiClientFactory: SelectAPIClientFactory,
         sessionLoginService: SelectSessionLoginServiceProtocol,
         registrationStore: SelectRegistrationStoreProtocol,
         pendingAvatar: SelectPendingAvatar,
         pendingContactsAccess: SelectPendingContactsAccess,
         roleCache: SelectRoleCache,
         links: SelectLinks) {
        self.navigationStackCoordinator = navigationStackCoordinator
        self.apiClientFactory = apiClientFactory
        apiClient = apiClientFactory.makeClient(nil)
        self.sessionLoginService = sessionLoginService
        self.registrationStore = registrationStore
        self.pendingAvatar = pendingAvatar
        self.pendingContactsAccess = pendingContactsAccess
        self.roleCache = roleCache
        self.links = links
    }
    
    func start(animated: Bool) {
        showPhoneLoginScreen()
        
        if let draft = registrationStore.draft {
            if draft.token.expiresAt > .now {
                showRoleScreen(draft: draft, animated: false)
            } else {
                registrationStore.draft = nil
            }
        }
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
                // Signing in to an account registered here earlier isn't a registration.
                pendingContactsAccess.setPending(false, for: userSession.clientProxy.userID)
                actionsSubject.send(.signInComplete(userSession: userSession))
            case .register(let token):
                let draft = SelectRegistrationDraft(phone: phoneNumber.e164, token: token)
                registrationStore.draft = draft
                showRoleScreen(draft: draft, animated: true)
            case .accountBlocked:
                showAccountBlockedScreen()
            case .back:
                navigationStackCoordinator.pop()
            }
        }
        .store(in: &cancellables)
        navigationStackCoordinator.push(coordinator)
    }
    
    private func showRoleScreen(draft: SelectRegistrationDraft, animated: Bool) {
        let coordinator = SelectRoleScreenCoordinator(role: draft.role)
        coordinator.actionsPublisher.sink { [weak self] action in
            guard let self else { return }
            switch action {
            case .continued(let role):
                var draft = draft
                draft.role = role
                registrationStore.draft = draft
                showProfileScreen(token: draft.token, role: role)
            }
        }
        .store(in: &cancellables)
        navigationStackCoordinator.push(coordinator, animated: animated)
    }
    
    private func showProfileScreen(token: SelectRegistrationToken, role: SelectSelfAssignedRole) {
        let coordinator = SelectRegistrationProfileScreenCoordinator(parameters: .init(token: token,
                                                                                       role: role,
                                                                                       apiClientFactory: apiClientFactory,
                                                                                       sessionLoginService: sessionLoginService,
                                                                                       termsURL: links.terms))
        coordinator.actionsPublisher.sink { [weak self] action in
            guard let self else { return }
            switch action {
            case .signedIn(let userSession, let role, let avatar):
                registrationStore.draft = nil
                // The tabs of the new session take the role from the cache.
                roleCache.setRole(role, for: userSession.clientProxy.userID)
                if let avatar {
                    pendingAvatar.save(avatar)
                }
                pendingContactsAccess.setPending(true, for: userSession.clientProxy.userID)
                actionsSubject.send(.signInComplete(userSession: userSession))
            case .registrationExpired:
                registrationStore.draft = nil
                navigationStackCoordinator.popToRoot()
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
