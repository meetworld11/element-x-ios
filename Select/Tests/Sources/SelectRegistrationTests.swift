//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Foundation
import Testing

struct SelectRoleScreenViewModelTests {
    @Test("A role is required before continuing")
    func continueWithRole() async throws {
        let viewModel = SelectRoleScreenViewModel(role: nil)
        #expect(!viewModel.context.viewState.canContinue)
        let deferredFailure = deferFailure(viewModel.actionsPublisher, timeout: .seconds(1)) { _ in true }
        viewModel.context.send(viewAction: .continue)
        try await deferredFailure.fulfill()
        
        viewModel.context.role = .manager
        let deferred = deferFulfillment(viewModel.actionsPublisher) { _ in true }
        viewModel.context.send(viewAction: .continue)
        let action = try await deferred.fulfill()
        
        #expect(viewModel.context.viewState.canContinue)
        guard case .continued(let role) = action else { return }
        #expect(role == .manager)
    }
}

struct SelectRegistrationProfileScreenViewModelTests {
    private var apiClient: SelectAPIClientMock!
    private var sessionLoginService: SelectSessionLoginServiceMock!
    private var viewModel: SelectRegistrationProfileScreenViewModel!
    
    private var context: SelectRegistrationProfileScreenViewModel.Context {
        viewModel.context
    }
    
    @Test("The profile registers with the consents, then signs in with the JWT")
    mutating func register() async throws {
        setupViewModel()
        try await fillProfile()
        #expect(context.viewState.canContinue)
        
        let deferred = deferFulfillment(viewModel.actionsPublisher) { _ in true }
        context.send(viewAction: .continue)
        let action = try await deferred.fulfill()
        
        guard case .signedIn(_, let role, let avatar) = action else {
            Issue.record("Unexpected action \(action)")
            return
        }
        #expect(avatar == Data([1, 2, 3]))
        #expect(role == .superuser, "The backend's role, not the chosen one")
        let request = try #require(apiClient.completeRegistrationReceivedRequest)
        #expect(request.role == .model)
        #expect(request.nick == "anna_k")
        #expect(request.cityID == "moscow")
        #expect(request.consents.map(\.type) == [.personalDataProcessing, .phonePublication])
        #expect(sessionLoginService.loginJwtReceivedJwt == "eyJhbGciOiJSUzI1NiJ9.eyJzdWIiOiJ1In0.c2ln")
    }
    
    @Test("Without the backend's profile the chosen role is used")
    mutating func roleFallback() async throws {
        setupViewModel()
        apiClient.profileUserIDReturnValue = .failure(SelectContract.error(of: .verifyOTP, status: 403, example: "blocked"))
        try await fillProfile()
        
        let deferred = deferFulfillment(viewModel.actionsPublisher) { _ in true }
        context.send(viewAction: .continue)
        let action = try await deferred.fulfill()
        
        guard case .signedIn(_, let role, _) = action else {
            Issue.record("Unexpected action \(action)")
            return
        }
        #expect(role == .model)
    }
    
    @Test("Without both consents the profile can't continue")
    mutating func consentsRequired() async throws {
        setupViewModel()
        try await fillProfile()
        
        context.acceptsPersonalData = false
        #expect(!context.viewState.canContinue)
        context.acceptsPersonalData = true
        context.acceptsTerms = false
        #expect(!context.viewState.canContinue)
    }
    
    @Test("Under 18 shows the state and never calls the backend")
    mutating func underage() async throws {
        setupViewModel()
        try await fillProfile()
        
        context.birthDate = SelectCalendarDate(year: 2008, month: 12, day: 15)
        #expect(context.viewState.isUnderage)
        #expect(!context.viewState.canContinue)
        context.send(viewAction: .continue)
        
        context.birthDate = SelectCalendarDate(year: 2008, month: 12, day: 14)
        #expect(!context.viewState.isUnderage)
        #expect(!apiClient.completeRegistrationCalled)
    }
    
    @Test("A taken nick shows the error at the field until the nick changes")
    mutating func nickTaken() async throws {
        setupViewModel()
        apiClient.completeRegistrationReturnValue = .failure(SelectContract.error(of: .completeRegistration, status: 409, example: "nickTaken"))
        try await fillProfile()
        
        let deferred = deferFulfillment(context.observe(\.viewState.isNickTaken)) { $0 }
        context.send(viewAction: .continue)
        try await deferred.fulfill()
        #expect(!sessionLoginService.loginJwtCalled)
        
        context.nick = "Anna K2"
        context.send(viewAction: .nickChanged)
        #expect(context.nick == "annak2")
        #expect(!context.viewState.isNickTaken)
    }
    
    @Test("The nick is shown with «@» and kept without it")
    mutating func nickText() {
        setupViewModel()
        #expect(context.nickText.isEmpty)
        
        context.nickText = "anna_k"
        #expect(context.nickText == "@anna_k")
        #expect(context.nick == "anna_k")
        
        context.nickText = "@anna_k2"
        #expect(context.nick == "anna_k2")
        
        // Only «@» is left once the nick is deleted.
        context.nickText = "@"
        #expect(context.nickText.isEmpty)
    }
    
    @Test("An expired registration token restarts the sign-in")
    mutating func registrationExpired() async throws {
        setupViewModel()
        apiClient.completeRegistrationReturnValue = .failure(SelectContract.error(of: .completeRegistration, status: 401, example: "default"))
        try await fillProfile()
        
        let deferred = deferFulfillment(viewModel.actionsPublisher) { $0.description == "registrationExpired" }
        context.send(viewAction: .continue)
        try await deferred.fulfill()
    }
    
    @Test("A failed Matrix login retries with the JWT instead of registering again")
    mutating func loginRetry() async throws {
        setupViewModel()
        sessionLoginService.loginJwtReturnValue = .failure(.failedLoggingIn)
        try await fillProfile()
        
        let deferredAlert = deferFulfillment(context.observe(\.viewState.bindings.alertInfo)) { $0 != nil }
        context.send(viewAction: .continue)
        try await deferredAlert.fulfill()
        
        sessionLoginService.loginJwtReturnValue = .success(UserSessionMock(.init()))
        let deferred = deferFulfillment(viewModel.actionsPublisher) { $0.description == "signedIn" }
        context.send(viewAction: .continue)
        try await deferred.fulfill()
        
        #expect(apiClient.completeRegistrationCallsCount == 1)
        #expect(sessionLoginService.loginJwtCallsCount == 2)
    }
    
    // MARK: - Helpers
    
    private mutating func setupViewModel() {
        apiClient = SelectAPIClientMock(.newUser)
        let profile = SelectContract.response(SelectProfile.self, of: .profile)
        apiClient.profileUserIDReturnValue = .success(SelectProfile(userID: profile.userID, phone: profile.phone, nick: profile.nick, cityID: profile.cityID,
                                                                    role: .superuser, status: profile.status, canMessage: profile.canMessage))
        sessionLoginService = SelectSessionLoginServiceMock()
        sessionLoginService.loginJwtReturnValue = .success(UserSessionMock(.init()))
        viewModel = SelectRegistrationProfileScreenViewModel(token: SelectRegistrationToken(registrationToken: "rt", expiresAt: .distantFuture),
                                                             role: .model,
                                                             apiClientFactory: .mock(apiClient),
                                                             sessionLoginService: sessionLoginService,
                                                             termsURL: .homeDirectory,
                                                             today: SelectCalendarDate(year: 2026, month: 12, day: 14))
    }
    
    private func fillProfile() async throws {
        let deferredCities = deferFulfillment(context.observe(\.viewState.cities)) { !$0.isEmpty }
        try await deferredCities.fulfill()
        context.displayName = "Анна"
        context.nick = "anna_k"
        context.cityID = "moscow"
        context.birthDate = SelectCalendarDate(year: 1999, month: 4, day: 12)
        context.avatar = Data([1, 2, 3])
        context.acceptsTerms = true
        context.acceptsPersonalData = true
    }
}

struct SelectRegistrationStoreTests {
    @Test("The keychain keeps the draft until it's cleared")
    func keychainRoundTrip() {
        let store = SelectKeychainRegistrationStore(accessGroup: InfoPlistReader.main.keychainAccessGroupIdentifier)
        store.draft = nil
        #expect(store.draft == nil)
        
        let draft = SelectRegistrationDraft(phone: "+79161234567",
                                            token: SelectRegistrationToken(registrationToken: "rt", expiresAt: Date(timeIntervalSince1970: 1_800_000_000)),
                                            role: .admin)
        store.draft = draft
        #expect(store.draft == draft)
        
        store.draft = nil
        #expect(store.draft == nil)
    }
}
