//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import SwiftUI

typealias SelectOTPScreenViewModelType = StateStoreViewModelV2<SelectOTPScreenViewState, SelectOTPScreenViewAction>

/// Checks the WhatsApp code: a known user signs in to Matrix with the JWT, a new number goes on to registration.
class SelectOTPScreenViewModel: SelectOTPScreenViewModelType {
    private let phoneNumber: SelectPhoneNumber
    private var requestID: String
    private var isRequestingCode = false
    private let apiClient: SelectAPIClientProtocol
    private let sessionLoginService: SelectSessionLoginServiceProtocol
    /// `nil` stops the resend countdown (previews).
    private let tick: Duration?
    private var countdownTask: Task<Void, Never>?
    
    private let actionsSubject: PassthroughSubject<SelectOTPScreenViewModelAction, Never> = .init()
    var actionsPublisher: AnyPublisher<SelectOTPScreenViewModelAction, Never> {
        actionsSubject.eraseToAnyPublisher()
    }
    
    init(phoneNumber: SelectPhoneNumber,
         challenge: SelectOTPChallenge,
         apiClient: SelectAPIClientProtocol,
         sessionLoginService: SelectSessionLoginServiceProtocol,
         tick: Duration? = .seconds(1)) {
        self.phoneNumber = phoneNumber
        requestID = challenge.requestID
        self.apiClient = apiClient
        self.sessionLoginService = sessionLoginService
        self.tick = tick
        super.init(initialViewState: SelectOTPScreenViewState(phoneDisplayString: phoneNumber.displayString,
                                                              resendCountdown: challenge.resendAfter))
        startCountdown()
    }
    
    override func process(viewAction: SelectOTPScreenViewAction) {
        switch viewAction {
        case .codeChanged:
            let digits = String(state.bindings.code.selectASCIIDigits.prefix(SelectOTPScreenViewState.codeLength))
            if digits != state.bindings.code {
                state.bindings.code = digits
            }
            if digits.count < SelectOTPScreenViewState.codeLength {
                state.error = nil
            } else {
                Task { await verify(code: digits) }
            }
        case .resend:
            Task { await resend() }
        }
    }
    
    // MARK: - Private
    
    private func verify(code: String) async {
        guard !state.isVerifying else { return }
        state.isVerifying = true
        defer { state.isVerifying = false }
        
        switch await apiClient.verifyOTP(requestID: requestID, code: code) {
        case .success(.login(let token)):
            await signIn(jwt: token.jwt)
        case .success(.registration(let token)):
            actionsSubject.send(.register(token))
        case .failure(.server(let error)) where error.code == .accountBlocked:
            actionsSubject.send(.accountBlocked)
        case .failure(let error):
            handle(error)
        }
    }
    
    private func signIn(jwt: String) async {
        switch await sessionLoginService.login(jwt: jwt) {
        case .success(let userSession):
            actionsSubject.send(.signedIn(userSession))
        case .failure(.accountLocked):
            actionsSubject.send(.accountBlocked)
        case .failure(let error):
            MXLog.error("Signing in with the JWT failed: \(error)")
            state.bindings.alertInfo = AlertInfo(id: .signInFailed,
                                                 title: SL10n.commonSelectErrorTitle,
                                                 message: SL10n.screenSelectOtpErrorSignInFailed)
        }
    }
    
    private func resend() async {
        guard state.resendCountdown == 0, !isRequestingCode else { return }
        isRequestingCode = true
        defer { isRequestingCode = false }
        
        switch await apiClient.requestOTP(phone: phoneNumber.e164) {
        case .success(let challenge):
            requestID = challenge.requestID
            state.bindings.code = ""
            state.error = nil
            state.resendCountdown = challenge.resendAfter
            startCountdown()
        case .failure(let error):
            handle(error)
        }
    }
    
    private func handle(_ error: SelectAPIError) {
        switch error {
        case .server(let serverError) where serverError.code == .invalidCode:
            state.error = .invalidCode
        case .server(let serverError) where serverError.code == .codeExpired:
            state.error = .codeExpired
        case .server(let serverError) where serverError.code == .rateLimited:
            state.error = .rateLimited(minutes: SelectRetryTime.minutes(serverError.retryAfter))
        default:
            MXLog.error("Checking the sign-in code failed: \(error)")
            state.bindings.alertInfo = AlertInfo(id: .serverUnavailable,
                                                 title: SL10n.commonSelectErrorTitle,
                                                 message: SL10n.commonSelectErrorServerUnavailable)
        }
    }
    
    private func startCountdown() {
        countdownTask?.cancel()
        guard let tick else { return }
        countdownTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: tick)
                guard let self, !Task.isCancelled, state.resendCountdown > 0 else { return }
                state.resendCountdown -= 1
            }
        }
    }
}
