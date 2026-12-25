//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Observation

/// The nick and the city of «Профиль» (`PATCH /me/profile`). The name and the photo are in Matrix: the upstream view model
/// of the screen saves them after these.
@Observable
final class SelectProfileEditModel {
    enum NickError {
        case taken
        case invalid
        
        var message: String {
            switch self {
            case .taken: SL10n.screenSelectProfileErrorNickTaken
            case .invalid: SL10n.screenSelectProfileErrorNickInvalid
            }
        }
    }
    
    enum SaveFailure {
        case noConnection
        case refused
        
        var message: String {
            switch self {
            case .noConnection: SL10n.commonSelectErrorServerUnavailable
            case .refused: SL10n.screenSelectProfileSaveFailed
            }
        }
    }
    
    /// The saved profile, `nil` until it loads.
    private(set) var profile: SelectProfile?
    private(set) var cities: [SelectCity]
    private(set) var nick: String
    var cityID: String?
    private(set) var isSaving = false
    private(set) var isNickTaken: Bool
    private(set) var isLoading = false
    private(set) var hasFailedLoading: Bool
    private(set) var saveFailure: SaveFailure?
    
    @ObservationIgnored private let apiClient: SelectAPIClientProtocol
    @ObservationIgnored private let userID: String
    
    /// `profile`, `cities`, a typed `nick`, `isNickTaken` and `hasFailedLoading` are what shows before `load()`, for previews.
    init(apiClient: SelectAPIClientProtocol,
         userID: String,
         profile: SelectProfile? = nil,
         cities: [SelectCity] = [],
         nick: String? = nil,
         isNickTaken: Bool = false,
         hasFailedLoading: Bool = false) {
        self.apiClient = apiClient
        self.userID = userID
        self.profile = profile
        self.cities = cities
        self.isNickTaken = isNickTaken
        self.hasFailedLoading = hasFailedLoading
        self.nick = nick ?? profile?.nick ?? ""
        cityID = profile?.cityID
    }
    
    /// The nick as people write it, with «@»; the backend takes it without.
    var nickText: String {
        get { nick.isEmpty ? "" : "@\(nick)" }
        set {
            let newNick = newValue.lowercased().filter { !$0.isWhitespace && $0 != "@" }
            // The field also writes back the text it was given.
            guard newNick != nick.lowercased() else { return }
            nick = newNick
            isNickTaken = false
        }
    }
    
    /// Why the changed nick can't be saved.
    var nickError: NickError? {
        guard update?.nick != nil else { return nil }
        if isNickTaken {
            return .taken
        }
        return nick.range(of: "^[a-z0-9_.]{3,32}$", options: .regularExpression) == nil ? .invalid : nil
    }
    
    var cityName: String? {
        cities.first { $0.id == cityID }?.name
    }
    
    /// What changed of the nick and the city, `nil` if nothing did.
    var update: SelectProfileUpdate? {
        guard let profile else { return nil }
        let update = SelectProfileUpdate(nick: nick == profile.nick ? nil : nick,
                                         cityID: cityID == profile.cityID ? nil : cityID)
        return update == SelectProfileUpdate() ? nil : update
    }
    
    /// Whether leaving the screen would lose something; the name and the photo are in the upstream state.
    func hasChanges(_ viewState: UserDetailsEditScreenViewState) -> Bool {
        // Unlike upstream's `canSave`, an erased name counts too: going back would lose it and the photo.
        update != nil || viewState.avatarDidChange || viewState.bindings.name != (viewState.currentUserProfile.displayName ?? "")
    }
    
    func canSave(_ viewState: UserDetailsEditScreenViewState) -> Bool {
        hasChanges(viewState) && !isSaving
            && !viewState.bindings.name.trimmingCharacters(in: .whitespaces).isEmpty
            && nickError == nil
    }
    
    func load() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        
        var hasFailedLoading = false
        async let profile = apiClient.profile(userID: userID)
        async let cities = apiClient.cities()
        
        switch await profile {
        case .success(let profile):
            // Coming back from the photo picker keeps what was typed.
            if self.profile == nil {
                show(profile)
            }
        case .failure(let error):
            MXLog.error("Failed loading my profile: \(error)")
            hasFailedLoading = self.profile == nil
        }
        
        switch await cities {
        case .success(let cities):
            self.cities = cities
        case .failure(let error):
            MXLog.error("Failed loading the cities: \(error)")
            hasFailedLoading = hasFailedLoading || self.cities.isEmpty
        }
        
        // A request cancelled with its screen didn't fail.
        self.hasFailedLoading = hasFailedLoading && !Task.isCancelled
    }
    
    /// Loads again after a failure, which is no longer shown.
    func retryLoading() async {
        hasFailedLoading = false
        await load()
    }
    
    /// Saves the nick and the city, then upstream the name and the photo, if they changed; upstream then closes the screen.
    ///
    /// If one part fails, the other isn't sent again with the next try.
    func save(_ context: UserDetailsEditScreenViewModel.Context) async {
        if await saveUpdate() {
            context.send(viewAction: .save)
        }
    }
    
    /// Back to the screen after the alert.
    func dismissFailure() {
        saveFailure = nil
    }
    
    // MARK: - Private
    
    /// Whether upstream can save its part.
    private func saveUpdate() async -> Bool {
        guard let update else { return true }
        guard !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }
        
        switch await apiClient.updateMyProfile(update) {
        case .success(let profile):
            show(profile)
            return true
        case .failure(.server(let error)) where error.code == .nickTaken:
            isNickTaken = true
            return false
        case .failure(let error):
            MXLog.error("Failed saving my profile: \(error)")
            saveFailure = switch error {
            case .network, .serverUnavailable: .noConnection
            default: .refused
            }
            return false
        }
    }
    
    private func show(_ profile: SelectProfile) {
        self.profile = profile
        nick = profile.nick
        cityID = profile.cityID
    }
}
