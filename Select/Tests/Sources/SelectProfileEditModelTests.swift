//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Testing

struct SelectProfileEditModelTests {
    static let profile = SelectProfile(userID: "@anna:select.test", phone: "+79161234567", nick: "anna_smirnova", cityID: "moscow",
                                       role: .model, status: .active, canMessage: false)
    
    let apiClient = SelectAPIClientMock(.existingUser)
    let clientProxy = ClientProxyMock(.init(userID: Self.profile.userID, displayName: "Анна"))
    let upstreamViewModel: UserDetailsEditScreenViewModel
    let model: SelectProfileEditModel
    
    init() {
        apiClient.profileUserIDReturnValue = .success(Self.profile)
        apiClient.citiesReturnValue = .success([SelectCity(id: "moscow", name: "Москва", groupCount: 12), SelectCity(id: "spb", name: "Петербург", groupCount: 7)])
        apiClient.updateMyProfileClosure = { update in
            .success(SelectProfile(userID: Self.profile.userID, phone: Self.profile.phone, nick: update.nick ?? Self.profile.nick,
                                   cityID: update.cityID ?? Self.profile.cityID, role: .model, status: .active, canMessage: false))
        }
        clientProxy.setUserDisplayNameReturnValue = .success(())
        upstreamViewModel = UserDetailsEditScreenViewModel(userSession: UserSessionMock(.init(clientProxy: clientProxy)),
                                                           mediaUploadingPreprocessor: .init(userSettings: .mock()),
                                                           appMediator: AppMediatorMock(.init()),
                                                           userIndicatorController: UserIndicatorControllerMock())
        model = SelectProfileEditModel(apiClient: apiClient, userID: Self.profile.userID)
    }
    
    @Test("The profile shows as saved, with nothing to save")
    func load() async {
        await model.load()
        
        #expect(model.nickText == "@anna_smirnova")
        #expect(model.cityName == "Москва")
        #expect(model.update == nil)
        #expect(!model.canSave(viewState()))
        #expect(!model.hasChanges(viewState()))
        #expect(!model.hasFailedLoading)
    }
    
    @Test("A profile that didn't load says so and loads with the next try", arguments: [true, false])
    func loadFailure(isProfileLoaded: Bool) async {
        if !isProfileLoaded {
            apiClient.profileUserIDReturnValue = .failure(.network)
        }
        let cities = apiClient.citiesReturnValue
        apiClient.citiesReturnValue = .failure(.network)
        
        await model.load()
        #expect(model.hasFailedLoading)
        #expect((model.profile != nil) == isProfileLoaded)
        
        apiClient.profileUserIDReturnValue = .success(Self.profile)
        apiClient.citiesReturnValue = cities
        await model.retryLoading()
        #expect(!model.hasFailedLoading)
        #expect(model.nickText == "@anna_smirnova")
        #expect(model.cityName == "Москва")
    }
    
    @Test("Loading cancelled with its screen isn't a failure")
    func loadCancelled() async {
        apiClient.profileUserIDReturnValue = .failure(.network)
        apiClient.citiesReturnValue = .failure(.network)
        
        let loading = Task { await model.load() }
        loading.cancel()
        await loading.value
        
        #expect(apiClient.profileUserIDCallsCount == 1)
        #expect(!model.hasFailedLoading)
    }
    
    @Test("Only what changed is sent; loading again keeps what was typed")
    func save() async {
        await model.load()
        model.nickText = "@Anna K2"
        await model.load()
        #expect(model.nickText == "@annak2")
        #expect(model.canSave(viewState()))
        
        await model.save(upstreamViewModel.context)
        #expect(apiClient.updateMyProfileReceivedUpdate == SelectProfileUpdate(nick: "annak2"))
        #expect(model.update == nil)
        
        model.cityID = "spb"
        await model.save(upstreamViewModel.context)
        #expect(apiClient.updateMyProfileReceivedUpdate == SelectProfileUpdate(cityID: "spb"))
    }
    
    @Test("The nick and the city are saved first, then the name; then the screen closes")
    func saveOrder() async throws {
        var saved: [String] = []
        apiClient.updateMyProfileClosure = { _ in
            saved.append("nick")
            return .success(Self.profile)
        }
        clientProxy.setUserDisplayNameClosure = { name in
            saved.append(name)
            return .success(())
        }
        await model.load()
        model.nickText = "@anna_k"
        upstreamViewModel.context.name = "Аня"
        
        let deferred = deferFulfillment(upstreamViewModel.actions) { $0.isDismiss }
        await model.save(upstreamViewModel.context)
        try await deferred.fulfill()
        
        #expect(saved == ["nick", "Аня"])
    }
    
    @Test("When only the name fails, the nick stays saved and isn't sent again")
    func nameFailure() async throws {
        clientProxy.setUserDisplayNameReturnValue = .failure(.forbiddenAccess)
        await model.load()
        model.nickText = "@anna_k"
        upstreamViewModel.context.name = "Аня"
        
        let deferredAlert = deferFulfillment(upstreamViewModel.context.observe(\.viewState.bindings.alertInfo)) { $0 != nil }
        await model.save(upstreamViewModel.context)
        try await deferredAlert.fulfill()
        #expect(model.nickText == "@anna_k")
        #expect(model.update == nil)
        #expect(model.canSave(upstreamViewModel.context.viewState), "The name is still to be saved")
        
        clientProxy.setUserDisplayNameReturnValue = .success(())
        let deferred = deferFulfillment(upstreamViewModel.actions) { $0.isDismiss }
        await model.save(upstreamViewModel.context)
        try await deferred.fulfill()
        #expect(apiClient.updateMyProfileCallsCount == 1)
        #expect(clientProxy.setUserDisplayNameCallsCount == 2)
    }
    
    @Test("A taken nick keeps the rest from being saved until it's changed")
    func nickTaken() async throws {
        await model.load()
        apiClient.updateMyProfileClosure = { _ in .failure(.server(SelectAPIServerError(status: 409, code: .nickTaken))) }
        model.nickText = "@olga"
        
        upstreamViewModel.context.name = "Аня"
        let deferredFailure = deferFailure(upstreamViewModel.actions, timeout: .seconds(1)) { _ in true }
        await model.save(upstreamViewModel.context)
        try await deferredFailure.fulfill()
        
        #expect(clientProxy.setUserDisplayNameCallsCount == 0)
        #expect(model.nickError == .taken)
        #expect(model.saveFailure == nil)
        #expect(!model.canSave(viewState()))
        model.nickText = "@olga_k"
        #expect(model.nickError == nil)
        #expect(model.canSave(viewState()))
    }
    
    @Test("A refused save keeps what was typed; only a missing connection is called one", arguments: [
        (.network, .noConnection),
        (.serverUnavailable, .noConnection),
        (.server(SelectAPIServerError(status: 422, code: .validationFailed)), .refused),
        (.invalidResponse, .refused)
    ] as [(SelectAPIError, SelectProfileEditModel.SaveFailure)])
    func saveFailure(error: SelectAPIError, failure: SelectProfileEditModel.SaveFailure) async {
        await model.load()
        apiClient.updateMyProfileClosure = { _ in .failure(error) }
        model.cityID = "spb"
        
        await model.save(upstreamViewModel.context)
        
        #expect(model.saveFailure == failure)
        #expect(model.cityID == "spb")
        model.dismissFailure()
        #expect(model.saveFailure == nil)
    }
    
    @Test("A nick needs 3 to 32 Latin letters, digits, «_» or «.»", arguments: [("ab", false), ("анна", false), ("anna.k_2", true), (String(repeating: "a", count: 33), false)])
    func nick(_ nick: String, isValid: Bool) async {
        await model.load()
        
        model.nickText = nick
        
        #expect(model.canSave(viewState()) == isValid)
        #expect(model.nickError == (isValid ? nil : .invalid))
        #expect(model.hasChanges(viewState()))
    }
    
    @Test("A changed name can be saved without the Select profile; an erased one can't, but leaving asks about it")
    func name() {
        #expect(!model.canSave(viewState()))
        #expect(model.canSave(viewState(name: "Аня")))
        #expect(!model.canSave(viewState(name: " ")))
        #expect(!model.hasChanges(viewState()))
        #expect(!model.canSave(viewState(name: "")))
        #expect(model.hasChanges(viewState(name: "")))
    }
    
    // MARK: - Helpers
    
    /// The upstream state of «Анна», the saved name.
    private func viewState(name: String = "Анна") -> UserDetailsEditScreenViewState {
        UserDetailsEditScreenViewState(currentUserProfile: UserProfile(userID: Self.profile.userID, displayName: "Анна"), bindings: .init(name: name))
    }
}

private extension UserDetailsEditScreenViewModelAction {
    var isDismiss: Bool {
        switch self {
        case .dismiss: true
        default: false
        }
    }
}
