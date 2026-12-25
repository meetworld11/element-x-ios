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
        let role = switch action {
        case .continued(let role): role
        }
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
        
        let (role, avatar) = try #require(action.signedIn)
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
        
        let signedIn = try #require(action.signedIn)
        #expect(signedIn.role == .model)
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
        let screen = context
        let client = try #require(apiClient)
        await waitForConfirmation(expectedCount: 0, timeout: .seconds(1)) { confirmation in
            client.completeRegistrationClosure = { _ in
                confirmation()
                return .failure(.network)
            }
            screen.send(viewAction: .continue)
        }
        
        context.birthDate = SelectCalendarDate(year: 2008, month: 12, day: 14)
        #expect(!context.viewState.isUnderage)
    }
    
    @Test("While the photo loads the profile can't continue without it")
    mutating func loadingPhoto() async throws {
        setupViewModel()
        try await fillProfile()
        #expect(context.viewState.canContinue)
        
        context.isLoadingPhoto = true
        #expect(!context.viewState.canContinue)
        
        context.isLoadingPhoto = false
        #expect(context.viewState.canContinue)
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

struct SelectCalendarDateTests {
    @Test("A picked date is Gregorian whatever the phone's calendar")
    func gregorianYear() {
        let gregorian = Calendar(identifier: .gregorian)
        let buddhist = Calendar(identifier: .buddhist)
        let birthDate = SelectCalendarDate(year: 1997, month: 3, day: 14)
        
        // The wheel in the phone's calendar returns the same moment.
        let picked = buddhist.date(from: DateComponents(year: 2540, month: 3, day: 14))
        #expect(picked == birthDate.date())
        #expect(picked.map { SelectCalendarDate($0) } == birthDate)
        #expect(birthDate.date() == gregorian.date(from: DateComponents(year: 1997, month: 3, day: 14)))
        #expect(birthDate.displayString.contains("1997"))
    }
}

/// The store is about the real keychain, so the tests clean it before and after.
final class SelectRegistrationStoreTests {
    private let store = SelectKeychainRegistrationStore(accessGroup: InfoPlistReader.main.keychainAccessGroupIdentifier)
    
    init() {
        store.draft = nil
    }
    
    isolated deinit {
        store.draft = nil
    }
    
    @Test("The keychain keeps the draft until it's cleared")
    func keychainRoundTrip() {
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

private extension SelectRegistrationProfileScreenViewModelAction {
    var signedIn: (role: SelectPlatformRole, avatar: Data?)? {
        switch self {
        case .signedIn(_, let role, let avatar): (role, avatar)
        default: nil
        }
    }
}
