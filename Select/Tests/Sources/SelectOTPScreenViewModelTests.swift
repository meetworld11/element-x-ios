//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Testing

struct SelectOTPScreenViewModelTests {
    private var apiClient: SelectAPIClientMock!
    private var sessionLoginService: SelectSessionLoginServiceMock!
    private var viewModel: SelectOTPScreenViewModel!
    
    private var context: SelectOTPScreenViewModel.Context {
        viewModel.context
    }
    
    @Test("A known number signs in to Matrix with the backend's JWT")
    mutating func existingUser() async throws {
        setupViewModel(.existingUser)
        let userSession = UserSessionMock(.init(clientProxy: ClientProxyMock(.init(userID: "@alice:select.test"))))
        sessionLoginService.loginJwtReturnValue = .success(userSession)
        
        let deferred = deferFulfillment(viewModel.actionsPublisher) { _ in true }
        enterCode("000000")
        let action = try await deferred.fulfill()
        
        let signedInSession = try #require(action.signedInSession)
        #expect(signedInSession.clientProxy.userID == "@alice:select.test")
        #expect(sessionLoginService.loginJwtReceivedJwt == "eyJhbGciOiJSUzI1NiJ9.eyJzdWIiOiJ1In0.c2ln")
        #expect(apiClient.verifyOTPRequestIDCodeReceivedArguments?.code == "000000")
    }
    
    @Test("A new number goes on to registration without a Matrix login")
    mutating func newUser() async throws {
        setupViewModel(.newUser)
        
        let deferred = deferFulfillment(viewModel.actionsPublisher) { _ in true }
        enterCode("000000")
        let action = try await deferred.fulfill()
        
        let token = try #require(action.registrationToken)
        #expect(token.registrationToken == "rt_9W1cQ0b6m3Jx2fYkzS7dLp4vNh8aE5uT")
        #expect(!sessionLoginService.loginJwtCalled)
    }
    
    @Test("A wrong code shows the error and clears it once the code is edited")
    mutating func invalidCode() async throws {
        setupViewModel(.existingUser)
        apiClient.verifyOTPRequestIDCodeReturnValue = .failure(SelectContract.error(of: .verifyOTP, status: 400, example: "invalidCode"))
        
        let deferred = deferFulfillment(context.observe(\.viewState.error)) { $0 == .invalidCode }
        enterCode("111111")
        try await deferred.fulfill()
        
        enterCode("11111")
        #expect(context.viewState.error == nil)
    }
    
    @Test("An expired code and too many wrong ones show their own error, the latter with the wait in minutes",
          arguments: [(SelectAPIServerError(status: 400, code: .codeExpired), SelectOTPScreenError.codeExpired),
                      (SelectAPIServerError(status: 429, code: .rateLimited, retryAfter: 900), .rateLimited(minutes: 15))])
    mutating func verifyFailure(serverError: SelectAPIServerError, expected: SelectOTPScreenError) async throws {
        setupViewModel(.existingUser)
        apiClient.verifyOTPRequestIDCodeReturnValue = .failure(.server(serverError))
        #expect(context.viewState.error == nil)
        
        let deferred = deferFulfillment(context.observe(\.viewState.error)) { $0 == expected }
        enterCode("111111")
        try await deferred.fulfill()
        #expect(context.alertInfo == nil)
    }
    
    @Test("Without the server the check ends in an alert", arguments: [SelectAPIError.serverUnavailable, .network, .invalidResponse])
    mutating func serverUnavailable(error: SelectAPIError) async throws {
        setupViewModel(.existingUser)
        apiClient.verifyOTPRequestIDCodeReturnValue = .failure(error)
        
        let deferred = deferFulfillment(context.observe(\.viewState.bindings.alertInfo)) { $0 != nil }
        enterCode("111111")
        try await deferred.fulfill()
        #expect(context.alertInfo?.id == .serverUnavailable)
        #expect(context.viewState.error == nil)
    }
    
    @Test("A failed Matrix login ends in an alert")
    mutating func signInFailure() async throws {
        setupViewModel(.existingUser)
        sessionLoginService.loginJwtReturnValue = .failure(.failedLoggingIn)
        
        let deferred = deferFulfillment(context.observe(\.viewState.bindings.alertInfo)) { $0 != nil }
        enterCode("000000")
        try await deferred.fulfill()
        #expect(context.alertInfo?.id == .signInFailed)
    }
    
    @Test("Digits of another script are sent as 0–9")
    mutating func nonASCIIDigits() async throws {
        setupViewModel(.newUser)
        
        let deferred = deferFulfillment(viewModel.actionsPublisher) { _ in true }
        enterCode("٠١٢٣٤٥")
        try await deferred.fulfill()
        
        #expect(context.code == "012345")
        #expect(apiClient.verifyOTPRequestIDCodeReceivedArguments?.code == "012345")
    }
    
    @Test("A blocked account is reported by the backend and by the Matrix login")
    mutating func accountBlocked() async throws {
        setupViewModel(.blocked)
        var deferred = deferFulfillment(viewModel.actionsPublisher) { $0.description == "accountBlocked" }
        enterCode("000000")
        try await deferred.fulfill()
        
        setupViewModel(.existingUser)
        sessionLoginService.loginJwtReturnValue = .failure(.accountLocked)
        deferred = deferFulfillment(viewModel.actionsPublisher) { $0.description == "accountBlocked" }
        enterCode("000000")
        try await deferred.fulfill()
    }
    
    @Test("A new code can't be requested before resendAfter, then resets the countdown")
    mutating func resend() async throws {
        setupViewModel(.existingUser, resendAfter: 45)
        #expect(context.viewState.resendCountdownString == "0:45")
        
        let screen = context
        await expectNoCodeRequest { screen.send(viewAction: .resend) }
        #expect(context.viewState.resendCountdown == 45)
        
        viewModel.state.resendCountdown = 0
        let deferred = deferFulfillment(context.observe(\.viewState.resendCountdown)) { $0 == 60 }
        context.send(viewAction: .resend)
        try await deferred.fulfill()
        #expect(apiClient.requestOTPPhoneReceivedPhone == "+79161234567")
    }
    
    @Test("A second tap before the answer doesn't request another code")
    mutating func resendTwice() async throws {
        setupViewModel(.existingUser, resendAfter: 0)
        let screen = context
        let client = try #require(apiClient)
        
        await waitForConfirmation(expectedCount: 1) { confirmation in
            client.requestOTPPhoneClosure = { _ in
                confirmation()
                // The answer never comes.
                return await withUnsafeContinuation { _ in }
            }
            screen.send(viewAction: .resend)
        }
        
        await expectNoCodeRequest { screen.send(viewAction: .resend) }
    }
    
    @Test("A failed new code shows the error and can be requested again",
          arguments: [(.server(SelectAPIServerError(status: 429, code: .rateLimited, retryAfter: 900)), .rateLimited(minutes: 15)),
                      (.serverUnavailable, nil)] as [(SelectAPIError, SelectOTPScreenError?)])
    mutating func resendFailure(error: SelectAPIError, expected: SelectOTPScreenError?) async throws {
        setupViewModel(.existingUser, resendAfter: 0)
        apiClient.requestOTPPhoneReturnValue = .failure(error)
        
        let deferred = deferFulfillment(context.observe(\.viewState)) { $0.error != nil || $0.bindings.alertInfo != nil }
        context.send(viewAction: .resend)
        try await deferred.fulfill()
        #expect(context.viewState.error == expected)
        #expect((context.alertInfo?.id == .serverUnavailable) == (expected == nil))
        
        apiClient.requestOTPPhoneReturnValue = .success(SelectOTPChallenge(requestID: "new", resendAfter: 60))
        let deferredResend = deferFulfillment(context.observe(\.viewState.resendCountdown)) { $0 == 60 }
        context.send(viewAction: .resend)
        try await deferredResend.fulfill()
    }
    
    // MARK: - Helpers
    
    private mutating func setupViewModel(_ scenario: SelectAPIClientMock.Scenario, resendAfter: Int = 60) {
        apiClient = SelectAPIClientMock(scenario)
        sessionLoginService = SelectSessionLoginServiceMock()
        viewModel = SelectOTPScreenViewModel(phoneNumber: SelectPhoneNumber(country: .russia, nationalNumber: "9161234567"),
                                             challenge: SelectOTPChallenge(requestID: "request", resendAfter: resendAfter),
                                             apiClient: apiClient,
                                             sessionLoginService: sessionLoginService,
                                             tick: nil)
    }
    
    private func expectNoCodeRequest(_ action: @escaping () -> Void) async {
        let client = apiClient!
        await waitForConfirmation(expectedCount: 0, timeout: .seconds(1)) { confirmation in
            client.requestOTPPhoneClosure = { _ in
                confirmation()
                return .failure(.network)
            }
            action()
        }
        client.requestOTPPhoneClosure = nil
    }
    
    private func enterCode(_ code: String) {
        context.code = code
        context.send(viewAction: .codeChanged)
    }
}

private extension SelectOTPScreenViewModelAction {
    var signedInSession: UserSessionProtocol? {
        switch self {
        case .signedIn(let userSession): userSession
        default: nil
        }
    }
    
    var registrationToken: SelectRegistrationToken? {
        switch self {
        case .register(let token): token
        default: nil
        }
    }
}
