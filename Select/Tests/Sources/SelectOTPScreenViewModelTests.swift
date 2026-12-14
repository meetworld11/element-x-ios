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
        
        guard case .signedIn(let signedInSession) = action else {
            Issue.record("Unexpected action \(action)")
            return
        }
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
        
        guard case .register(let token) = action else {
            Issue.record("Unexpected action \(action)")
            return
        }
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
    
    @Test("Too many wrong codes show the wait in minutes")
    mutating func rateLimited() async throws {
        setupViewModel(.existingUser)
        apiClient.verifyOTPRequestIDCodeReturnValue = .failure(SelectContract.error(of: .verifyOTP, status: 429, example: "otpRateLimited"))
        
        let deferred = deferFulfillment(context.observe(\.viewState.error)) { $0 == .rateLimited(minutes: 15) }
        enterCode("111111")
        try await deferred.fulfill()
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
        
        context.send(viewAction: .resend)
        #expect(context.viewState.resendCountdown == 45)
        #expect(!apiClient.requestOTPPhoneCalled)
        
        viewModel.state.resendCountdown = 0
        let deferred = deferFulfillment(context.observe(\.viewState.resendCountdown)) { $0 == 60 }
        context.send(viewAction: .resend)
        try await deferred.fulfill()
        #expect(apiClient.requestOTPPhoneReceivedPhone == "+79161234567")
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
    
    private func enterCode(_ code: String) {
        context.code = code
        context.send(viewAction: .codeChanged)
    }
}
