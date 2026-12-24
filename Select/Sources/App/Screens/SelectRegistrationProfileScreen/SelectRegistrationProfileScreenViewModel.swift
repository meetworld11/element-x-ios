//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import SwiftUI

typealias SelectRegistrationProfileScreenViewModelType = StateStoreViewModelV2<SelectRegistrationProfileScreenViewState,
    SelectRegistrationProfileScreenViewAction>

/// «Ваш профиль»: completes the registration with the backend, then signs in to Matrix with the JWT.
///
/// There's no Matrix session until `completeRegistration` succeeds.
class SelectRegistrationProfileScreenViewModel: SelectRegistrationProfileScreenViewModelType {
    /// The version of the consents the user gives.
    static let consentVersion = "2026-12-01"
    
    private let token: SelectRegistrationToken
    private let role: SelectSelfAssignedRole
    private let apiClientFactory: SelectAPIClientFactory
    private let apiClient: SelectAPIClientProtocol
    private let sessionLoginService: SelectSessionLoginServiceProtocol
    /// The JWT of a completed registration: a failed Matrix login retries with it, the token is used up.
    private var loginJWT: String?
    
    private let actionsSubject: PassthroughSubject<SelectRegistrationProfileScreenViewModelAction, Never> = .init()
    var actionsPublisher: AnyPublisher<SelectRegistrationProfileScreenViewModelAction, Never> {
        actionsSubject.eraseToAnyPublisher()
    }
    
    init(token: SelectRegistrationToken,
         role: SelectSelfAssignedRole,
         apiClientFactory: SelectAPIClientFactory,
         sessionLoginService: SelectSessionLoginServiceProtocol,
         termsURL: URL,
         today: SelectCalendarDate = SelectCalendarDate(.now)) {
        self.token = token
        self.role = role
        self.apiClientFactory = apiClientFactory
        apiClient = apiClientFactory.makeClient(nil)
        self.sessionLoginService = sessionLoginService
        super.init(initialViewState: SelectRegistrationProfileScreenViewState(today: today, termsURL: termsURL))
        Task { await loadCities() }
    }
    
    override func process(viewAction: SelectRegistrationProfileScreenViewAction) {
        switch viewAction {
        case .nickChanged:
            let nick = state.bindings.nick.lowercased().filter { !$0.isWhitespace && $0 != "@" }
            if nick != state.bindings.nick {
                state.bindings.nick = nick
            }
            state.isNickTaken = false
        case .continue:
            Task { await register() }
        }
    }
    
    // MARK: - Private
    
    private func loadCities() async {
        switch await apiClient.cities() {
        case .success(let cities):
            state.cities = cities
        case .failure(let error):
            MXLog.error("Loading the cities failed: \(error)")
        }
    }
    
    private func register() async {
        if let loginJWT {
            state.isSubmitting = true
            await signIn(jwt: loginJWT)
            state.isSubmitting = false
            return
        }
        guard state.canContinue, let cityID = state.bindings.cityID, let birthDate = state.bindings.birthDate else { return }
        state.isSubmitting = true
        defer { state.isSubmitting = false }
        
        let request = SelectRegistrationRequest(registrationToken: token.registrationToken,
                                                role: role,
                                                nick: state.bindings.nick,
                                                displayName: state.bindings.displayName.trimmingCharacters(in: .whitespaces),
                                                cityID: cityID,
                                                birthDate: birthDate,
                                                consents: [.init(type: .personalDataProcessing, version: Self.consentVersion),
                                                           .init(type: .phonePublication, version: Self.consentVersion)])
        
        switch await apiClient.completeRegistration(request) {
        case .success(let loginToken):
            loginJWT = loginToken.jwt
            await signIn(jwt: loginToken.jwt)
        case .failure(.server(let error)) where error.code == .nickTaken:
            state.isNickTaken = true
        case .failure(.server(let error)) where error.status == 401:
            actionsSubject.send(.registrationExpired)
        case .failure(let error):
            MXLog.error("Completing the registration failed: \(error)")
            showFailure()
        }
    }
    
    private func signIn(jwt: String) async {
        switch await sessionLoginService.login(jwt: jwt) {
        case .success(let userSession):
            let role = await platformRole(userID: userSession.clientProxy.userID)
            actionsSubject.send(.signedIn(userSession, role: role, avatar: state.bindings.avatar))
        case .failure(let error):
            MXLog.error("Signing in after the registration failed: \(error)")
            showFailure()
        }
    }
    
    /// The role the backend gave: a superuser's number registers with one of the ordinary roles.
    private func platformRole(userID: String) async -> SelectPlatformRole {
        switch await apiClientFactory.makeClient(userID).profile(userID: userID) {
        case .success(let profile):
            return profile.role
        case .failure(let error):
            MXLog.error("Loading the role after the registration failed: \(error)")
            return SelectPlatformRole(rawValue: role.rawValue) ?? .model
        }
    }
    
    private func showFailure() {
        state.bindings.alertInfo = AlertInfo(id: .failed,
                                             title: SL10n.commonSelectErrorTitle,
                                             message: SL10n.commonSelectErrorServerUnavailable)
    }
}
