//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import SwiftUI

typealias SelectReauthCodeScreenViewModelType = StateStoreViewModelV2<SelectReauthCodeScreenViewState, SelectReauthCodeScreenViewAction>

/// Confirms the signed-in user by a WhatsApp code (`/auth/reauth/*`) and hands out the one-time reauth code.
///
/// A new code is requested when the screen is shown, not with the view model, which SwiftUI may create again: every attempt needs a fresh one.
class SelectReauthCodeScreenViewModel: SelectReauthCodeScreenViewModelType {
    private let apiClient: SelectAPIClientProtocol
    private let userID: String
    /// `nil` stops the resend countdown (previews).
    private let tick: Duration?
    private var requestID: String?
    private var hasAppeared = false
    private var isRequestingCode = false
    private var countdownTask: Task<Void, Never>?
    
    private let actionsSubject: PassthroughSubject<SelectReauthCodeScreenViewModelAction, Never> = .init()
    var actionsPublisher: AnyPublisher<SelectReauthCodeScreenViewModelAction, Never> {
        actionsSubject.eraseToAnyPublisher()
    }
    
    init(purpose: SelectReauthPurpose, apiClient: SelectAPIClientProtocol, userID: String, tick: Duration? = .seconds(1)) {
        self.apiClient = apiClient
        self.userID = userID
        self.tick = tick
        super.init(initialViewState: SelectReauthCodeScreenViewState(purpose: purpose))
    }
    
    override func process(viewAction: SelectReauthCodeScreenViewAction) {
        switch viewAction {
        case .appeared:
            guard !hasAppeared else { return }
            hasAppeared = true
            Task { await requestCode(loadingPhone: true) }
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
            guard state.resendCountdown == 0 else { return }
            Task { await requestCode() }
        }
    }
    
    // MARK: - Private
    
    private func loadPhone() async {
        guard case let .success(profile) = await apiClient.profile(userID: userID) else { return }
        state.phoneDisplayString = SelectPhoneNumber(e164: profile.phone)?.displayString ?? profile.phone
    }
    
    private func requestCode(loadingPhone: Bool = false) async {
        guard !isRequestingCode else { return }
        isRequestingCode = true
        defer { isRequestingCode = false }
        
        if loadingPhone {
            await loadPhone()
        }
        switch await apiClient.requestReauth() {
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
    
    private func verify(code: String) async {
        guard let requestID, !state.isVerifying else { return }
        state.isVerifying = true
        defer { state.isVerifying = false }
        
        switch await apiClient.verifyReauth(requestID: requestID, code: code) {
        case .success(let reauthCode):
            actionsSubject.send(.verified(reauthCode: reauthCode.reauthCode))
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
            MXLog.error("The WhatsApp reauth failed: \(error)")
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
