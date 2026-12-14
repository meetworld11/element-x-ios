//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import SwiftUI

typealias SelectPhoneLoginScreenViewModelType = StateStoreViewModelV2<SelectPhoneLoginScreenViewState, SelectPhoneLoginScreenViewAction>

/// Sends a sign-in code to WhatsApp and waits until it's delivered.
class SelectPhoneLoginScreenViewModel: SelectPhoneLoginScreenViewModelType {
    /// How many times the delivery status is checked before moving on to the code screen anyway.
    static let maxStatusChecks = 15
    
    private let apiClient: SelectAPIClientProtocol
    private let statusInterval: Duration
    /// The field as last formatted, to tell a deleted separator from typing.
    private var formattedNumber = ""
    
    private let actionsSubject: PassthroughSubject<SelectPhoneLoginScreenViewModelAction, Never> = .init()
    var actionsPublisher: AnyPublisher<SelectPhoneLoginScreenViewModelAction, Never> {
        actionsSubject.eraseToAnyPublisher()
    }
    
    init(apiClient: SelectAPIClientProtocol, termsURL: URL, statusInterval: Duration = .seconds(1)) {
        self.apiClient = apiClient
        self.statusInterval = statusInterval
        super.init(initialViewState: SelectPhoneLoginScreenViewState(termsURL: termsURL))
    }
    
    override func process(viewAction: SelectPhoneLoginScreenViewAction) {
        switch viewAction {
        case .requestCode:
            Task { await requestCode() }
        case .selectCountry(let country):
            state.bindings.country = country
            state.bindings.isCountryPickerPresented = false
            state.bindings.countrySearch = ""
            reformatNumber()
        case .numberChanged:
            state.error = nil
            reformatNumber()
        }
    }
    
    // MARK: - Private
    
    /// Groups the digits; deleting a separator deletes the digit before it, otherwise formatting would put it back.
    private func reformatNumber() {
        let text = state.bindings.nationalNumber
        var digits = text.filter(\.isNumber)
        if digits == formattedNumber.filter(\.isNumber), text.count < formattedNumber.count {
            digits = String(digits.dropLast())
        }
        formattedNumber = SelectPhoneNumber.format(digits, country: state.bindings.country)
        if formattedNumber != text {
            state.bindings.nationalNumber = formattedNumber
        }
    }
    
    private func requestCode() async {
        guard let phoneNumber = state.phoneNumber, !state.isLoading else { return }
        state.isLoading = true
        state.error = nil
        defer { state.isLoading = false }
        
        switch await apiClient.requestOTP(phone: phoneNumber.e164) {
        case .success(let challenge):
            if await waitForDelivery(of: challenge) {
                actionsSubject.send(.codeSent(phoneNumber: phoneNumber, challenge: challenge))
            } else {
                state.error = .notOnWhatsApp
            }
        case .failure(let error):
            handle(error)
        }
    }
    
    /// `false` when the number has no WhatsApp; still pending after the last check counts as delivered.
    private func waitForDelivery(of challenge: SelectOTPChallenge) async -> Bool {
        for _ in 0..<Self.maxStatusChecks {
            switch await apiClient.otpStatus(requestID: challenge.requestID) {
            case .success(.delivered):
                return true
            case .success(.notOnWhatsApp):
                return false
            case .success(.pending), .failure:
                try? await Task.sleep(for: statusInterval)
            }
        }
        return true
    }
    
    private func handle(_ error: SelectAPIError) {
        switch error {
        case .server(let serverError) where serverError.code == .rateLimited:
            state.error = .rateLimited(minutes: SelectRetryTime.minutes(serverError.retryAfter))
        case .server(let serverError) where serverError.code == .validationFailed:
            state.error = .invalidNumber
        default:
            MXLog.error("Requesting a sign-in code failed: \(error)")
            state.bindings.alertInfo = AlertInfo(id: .serverUnavailable,
                                                 title: SL10n.commonSelectErrorTitle,
                                                 message: SL10n.commonSelectErrorServerUnavailable)
        }
    }
}

/// Rounds a `retryAfter` in seconds up to whole minutes for the error texts.
enum SelectRetryTime {
    static func minutes(_ seconds: Int?) -> Int {
        max(1, Int((Double(seconds ?? 60) / 60).rounded(.up)))
    }
}
