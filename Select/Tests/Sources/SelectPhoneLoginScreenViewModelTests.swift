//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Foundation
import Testing

struct SelectPhoneLoginScreenViewModelTests {
    private var apiClient: SelectAPIClientMock!
    private var viewModel: SelectPhoneLoginScreenViewModel!
    
    private var context: SelectPhoneLoginScreenViewModel.Context {
        viewModel.context
    }
    
    @Test("A delivered code moves on with the number in E.164")
    mutating func codeDelivered() async throws {
        setupViewModel(.existingUser)
        enterNumber("9161234567")
        #expect(context.viewState.canRequestCode)
        
        let deferred = deferFulfillment(viewModel.actionsPublisher) { _ in true }
        context.send(viewAction: .requestCode)
        let action = try await deferred.fulfill()
        
        guard case let .codeSent(phoneNumber, challenge) = action else {
            Issue.record("Unexpected action \(action)")
            return
        }
        #expect(phoneNumber.e164 == "+79161234567")
        #expect(challenge.resendAfter == 60)
        #expect(apiClient.requestOTPPhoneReceivedPhone == "+79161234567")
        #expect(context.viewState.error == nil)
    }
    
    @Test("The empty field shows a complete number of every country")
    mutating func numberExample() {
        setupViewModel(.existingUser)
        #expect(context.viewState.numberExample == "900 000-00-00")
        for country in SelectCountry.all {
            context.country = country
            #expect(SelectPhoneNumber(country: country, nationalNumber: context.viewState.numberExample).isValid)
        }
    }
    
    @Test("A number without WhatsApp stays on the screen with the error")
    mutating func notOnWhatsApp() async throws {
        setupViewModel(.notOnWhatsApp)
        enterNumber("9161234567")
        
        let deferredFailure = deferFailure(viewModel.actionsPublisher, timeout: .seconds(1)) { _ in true }
        let deferred = deferFulfillment(context.observe(\.viewState.error)) { $0 == .notOnWhatsApp }
        context.send(viewAction: .requestCode)
        try await deferred.fulfill()
        try await deferredFailure.fulfill()
        
        #expect(!context.viewState.isLoading)
    }
    
    @Test("Too many codes show the wait in minutes")
    mutating func rateLimited() async throws {
        setupViewModel(.otpRateLimited)
        enterNumber("9161234567")
        
        let deferred = deferFulfillment(context.observe(\.viewState.error)) { $0 == .rateLimited(minutes: 15) }
        context.send(viewAction: .requestCode)
        try await deferred.fulfill()
    }
    
    @Test("Other refusals show an error under the field or an alert",
          arguments: [(.server(SelectAPIServerError(status: 400, code: .validationFailed)), .invalidNumber),
                      (.serverUnavailable, nil),
                      (.network, nil)] as [(SelectAPIError, SelectPhoneLoginScreenError?)])
    mutating func requestFailure(error: SelectAPIError, expected: SelectPhoneLoginScreenError?) async throws {
        setupViewModel(.existingUser)
        apiClient.requestOTPPhoneReturnValue = .failure(error)
        enterNumber("9161234567")
        #expect(context.viewState.error == nil)
        
        let deferred = deferFulfillment(context.observe(\.viewState)) { $0.error != nil || $0.bindings.alertInfo != nil }
        context.send(viewAction: .requestCode)
        try await deferred.fulfill()
        #expect(context.viewState.error == expected)
        #expect((context.alertInfo?.id == .serverUnavailable) == (expected == nil))
    }
    
    @Test("A short number can't request a code")
    mutating func incompleteNumber() {
        setupViewModel(.existingUser)
        enterNumber("916123")
        
        #expect(!context.viewState.canRequestCode)
    }
    
    @Test("The number is grouped as it's typed and regrouped for another country")
    mutating func formatting() {
        setupViewModel(.existingUser)
        enterNumber("9161234567")
        #expect(context.nationalNumber == "916 123-45-67")
        
        context.send(viewAction: .selectCountry(SelectCountry.all[1]))
        
        #expect(context.country.dialCode == "44")
        #expect(context.nationalNumber == "9161234567")
        #expect(context.viewState.phoneNumber?.e164 == "+449161234567")
    }
    
    @Test("Deleting a separator deletes the digit before it")
    mutating func deleteSeparator() {
        setupViewModel(.existingUser)
        enterNumber("9161234567")
        #expect(context.nationalNumber == "916 123-45-67")
        
        enterNumber("916 123-4567")
        
        #expect(context.nationalNumber == "916 123-45-6")
        #expect(context.viewState.phoneNumber == nil)
    }
    
    @Test("Countries are found by name or code")
    mutating func countrySearch() {
        setupViewModel(.existingUser)
        #expect(context.viewState.countries.count == SelectCountry.all.count)
        
        context.countrySearch = "+97"
        
        #expect(context.viewState.countries.map(\.id) == ["AE"])
        
        // The USA has a shorter name than the system's, found by both.
        context.countrySearch = SL10n.commonSelectCountryUs
        #expect(context.viewState.countries.map(\.name) == [SL10n.commonSelectCountryUs])
        context.countrySearch = Locale.current.localizedString(forRegionCode: "US") ?? ""
        #expect(context.viewState.countries.map(\.id) == ["US"])
    }
    
    // MARK: - Helpers
    
    private mutating func setupViewModel(_ scenario: SelectAPIClientMock.Scenario) {
        apiClient = SelectAPIClientMock(scenario)
        viewModel = SelectPhoneLoginScreenViewModel(apiClient: apiClient, termsURL: .homeDirectory, statusInterval: .zero)
    }
    
    private func enterNumber(_ number: String) {
        context.nationalNumber = number
        context.send(viewAction: .numberChanged)
    }
}
