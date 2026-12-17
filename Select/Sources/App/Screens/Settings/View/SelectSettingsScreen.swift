//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The Select settings (Figma «Настройки» 1:1589): profile, privacy, requests, notifications, security, blocked users,
/// signing out and deleting the account. No upstream account deactivation (AC-C20).
struct SelectSettingsScreen: View {
    @Bindable var context: SettingsScreenViewModel.Context
    let runtime: SelectRuntime
    let contactsStore: SelectContactsStoreProtocol
    
    /// The backend profile before it loads, for previews.
    var initialProfile: SelectProfile?
    
    @State private var loadedProfile: SelectProfile?
    @State private var sheet: Sheet?
    
    enum Sheet: Identifiable {
        case dmPolicy
        case myRequests
        case deleteAccount
        
        var id: Self {
            self
        }
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.s20) {
                profile
                VStack(spacing: 0) {
                    row(SL10n.screenSelectSettingsDmPolicy, icon: .handPalm, identifier: SelectA11yIdentifiers.settingsDMPolicy) { sheet = .dmPolicy }
                    row(SL10n.screenSelectMyRequestsTitle, icon: .userPlus) { sheet = .myRequests }
                    row(SL10n.screenSelectSettingsNotifications, icon: .bell) { context.send(viewAction: .notifications) }
                    row(SL10n.screenSelectSettingsSecurity, icon: .shieldCheck, detail: SL10n.screenSelectSettingsSecurityDetails) { context.send(viewAction: .secureBackup) }
                    row(SL10n.screenSelectSettingsBlocked, icon: .prohibit) { context.send(viewAction: .moderationAndSafety) }
                }
                .selectCard()
                row(SL10n.screenSelectSettingsAbout, icon: .fileText) { context.send(viewAction: .about) }
                    .selectCard()
                dangerRow(SL10n.actionSelectSignOut, identifier: SelectA11yIdentifiers.settingsLogout) { context.send(viewAction: .logout) }
                dangerRow(SL10n.actionSelectDeleteAccount, identifier: SelectA11yIdentifiers.settingsDeleteAccount) { sheet = .deleteAccount }
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s8)
        }
        .background(Color.select.bgSecondary.ignoresSafeArea())
        .navigationTitle(SL10n.screenSelectTabSettings)
        .navigationBarTitleDisplayMode(.large)
        .task { await loadProfile() }
        .sheet(item: $sheet) { sheet in
            if let session = runtime.sessionContext {
                switch sheet {
                case .dmPolicy:
                    SelectDMPolicyScreen(model: SelectDMPolicyModel(apiClient: session.apiClient, contactsStore: contactsStore, userID: session.userID))
                case .myRequests:
                    NavigationStack {
                        SelectMyRequestsScreen(apiClient: session.apiClient, mediaProvider: session.mediaProvider) { group in
                            self.sheet = nil
                            runtime.knownGroups[group.roomID] = group
                            runtime.openRoute?(.room(roomID: group.roomID, via: []))
                        }
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                SelectHeaderButton(title: SL10n.actionSelectDone) { self.sheet = nil }
                            }
                        }
                    }
                case .deleteAccount:
                    SelectDeleteAccountScreen(apiClient: session.apiClient, userID: session.userID) {
                        self.sheet = nil
                        // The token is gone with the account: sign out locally.
                        context.send(viewAction: .logout)
                    }
                }
            }
        }
    }
    
    private var profile: some View {
        Button { context.send(viewAction: .userDetails) } label: {
            HStack(spacing: Spacing.s16) {
                SelectRemoteImage(url: context.viewState.userProfile.avatarURL,
                                  name: context.viewState.userProfile.displayName ?? context.viewState.userProfile.id,
                                  mediaProvider: context.mediaProvider, width: 64, height: 64)
                VStack(alignment: .leading, spacing: 0) {
                    Text(context.viewState.userProfile.displayName ?? context.viewState.userProfile.id)
                        .font(.select.bodyEmphasis)
                        .foregroundStyle(.select.textPrimary)
                    Text(profileDetails)
                        .font(.select.bodySecondary)
                        .foregroundStyle(.select.textSecondary)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                SelectIconView(.caretRight, size: 16)
                    .foregroundStyle(.select.textSecondary)
            }
            .padding(Spacing.s16)
            .selectCard()
        }
        .buttonStyle(.plain)
        .accessibilityHint(SL10n.screenSelectSettingsEditProfile)
    }
    
    /// «@anna_smirnova · Москва» once the backend's profile loads; the city once a screen with cities loaded them.
    private var profileDetails: String {
        guard let profile = loadedProfile ?? initialProfile else { return SL10n.screenSelectSettingsEditProfile }
        return ["@\(profile.nick)", runtime.cityNames[profile.cityID]].compactMap(\.self).joined(separator: " · ")
    }
    
    private func loadProfile() async {
        guard let session = runtime.sessionContext, case let .success(profile) = await session.apiClient.profile(userID: session.userID) else { return }
        loadedProfile = profile
        if runtime.cityNames.isEmpty, case let .success(cities) = await session.apiClient.cities() {
            runtime.cityNames = Dictionary(cities.map { ($0.id, $0.name) }) { first, _ in first }
        }
    }
    
    private func row(_ title: String, icon: SelectIcon, detail: String? = nil, identifier: String? = nil, action: @escaping () -> Void) -> some View {
        SelectListRow(title: title, icon: icon, accessory: detail.map { .detail($0) } ?? .chevron, action: action)
            .accessibilityIdentifier(identifier ?? "")
    }
    
    /// «Выйти», «Удалить аккаунт»: each in its own card, centred.
    private func dangerRow(_ title: String, identifier: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.select.body)
                .foregroundStyle(.select.danger)
                .frame(maxWidth: .infinity, minHeight: 52)
                .selectCard()
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }
}

/// «Кто может писать мне» (Figma «Приватность» 1:1655). The contact sync and «Кто может найти меня» aren't in v1.
struct SelectDMPolicyScreen: View {
    @Environment(\.dismiss) private var dismiss
    /// The sheet's own: the settings make a new one on each of their updates.
    @State var model: SelectDMPolicyModel
    
    var body: some View {
        NavigationStack {
            SelectNestedScreen(title: SL10n.screenSelectSettingsDmPolicy) {
                VStack(spacing: 0) {
                    option(.everyone, title: SL10n.screenSelectDmPolicyEveryone)
                    option(.sharedGroups, title: SL10n.screenSelectDmPolicySharedGroups)
                    option(.contacts, title: SL10n.screenSelectDmPolicyContacts)
                }
                .selectCard()
                Text(SL10n.screenSelectDmPolicyFootnote)
                    .font(.select.caption)
                    .foregroundStyle(.select.textSecondary)
                    .padding(.horizontal, Spacing.s4)
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    SelectHeaderButton(title: SL10n.actionSelectDone) { dismiss() }
                }
            }
            .task { await model.load() }
        }
    }
    
    private func option(_ policy: SelectDMPolicy, title: String) -> some View {
        SelectListRow(title: title, accessory: .radio(isSelected: model.policy == policy)) {
            Task { await model.select(policy) }
        }
    }
}

/// Deleting the account: a WhatsApp code, then `DELETE /me` (AC-C20).
struct SelectDeleteAccountScreen: View {
    @Environment(\.dismiss) private var dismiss
    let apiClient: SelectAPIClientProtocol
    let userID: String
    let onDeleted: () -> Void
    
    @State private var viewModel: SelectReauthCodeScreenViewModel?
    @State private var model: SelectDeleteAccountModel?
    
    var body: some View {
        NavigationStack {
            Group {
                if let viewModel {
                    SelectReauthCodeScreen(context: viewModel.context)
                } else {
                    ProgressView()
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    SelectHeaderButton(title: SL10n.actionSelectCancel) { dismiss() }
                }
            }
            .alert(SL10n.screenSelectGroupManagementFailed, isPresented: .constant(model?.hasFailed == true)) {
                Button(SL10n.actionSelectDone) { dismiss() }
            }
        }
        .task {
            let viewModel = SelectReauthCodeScreenViewModel(purpose: .deleteAccount, apiClient: apiClient, userID: userID)
            let model = SelectDeleteAccountModel(apiClient: apiClient)
            self.viewModel = viewModel
            self.model = model
            for await action in viewModel.actionsPublisher.values {
                if case .verified(let reauthCode) = action, await model.delete(reauthCode: reauthCode) {
                    onDeleted()
                    return
                }
            }
        }
    }
}

/// `DELETE /me` with the code from the reauthentication.
@MainActor @Observable
final class SelectDeleteAccountModel {
    private(set) var hasFailed = false
    @ObservationIgnored private let apiClient: SelectAPIClientProtocol
    
    init(apiClient: SelectAPIClientProtocol) {
        self.apiClient = apiClient
    }
    
    /// Whether the account is gone; the caller then signs out locally.
    func delete(reauthCode: String) async -> Bool {
        guard !reauthCode.isEmpty else { return false }
        switch await apiClient.deleteMe(reauthCode: reauthCode) {
        case .success:
            return true
        case .failure(let error):
            MXLog.error("Failed deleting the account: \(error)")
            hasFailed = true
            return false
        }
    }
}

// MARK: - Previews

struct SelectSettingsScreen_Previews: PreviewProvider, TestablePreview {
    static let profile = SelectProfile(userID: "@anna:select.test", phone: "+7 916 555-04-18", nick: "anna_smirnova", cityID: "moscow",
                                       role: .model, status: .active, canMessage: false)
    static let runtime: SelectRuntime = {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.profileUserIDReturnValue = .success(profile)
        let runtime = SelectRuntime()
        runtime.startSession(SelectSessionContext(userID: profile.userID, apiClient: apiClient))
        runtime.cityNames = ["moscow": "Москва"]
        return runtime
    }()
    
    static let viewModel: SettingsScreenViewModel = {
        let userSession = UserSessionMock(.init(clientProxy: ClientProxyMock(.init(userID: profile.userID, displayName: "Анна Смирнова"))))
        return SettingsScreenViewModel(userSession: userSession,
                                       availableSessionsPublisher: .init([.init(userSession: userSession)]),
                                       isInSecondaryWindow: false,
                                       userIndicatorController: UserIndicatorControllerMock())
    }()
    
    static var previews: some View {
        NavigationStack {
            SelectSettingsScreen(context: viewModel.context, runtime: runtime, contactsStore: SelectFixedContactsStore(access: .authorized), initialProfile: profile)
        }
        .snapshotPreferences(expect: viewModel.context.observe(\.viewState.userProfile).map { $0.displayName != nil })
    }
}

struct SelectDMPolicyScreen_Previews: PreviewProvider, TestablePreview {
    static let apiClient: SelectAPIClientMock = {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.dmPolicyReturnValue = .success(.sharedGroups)
        return apiClient
    }()
    
    static var previews: some View {
        SelectDMPolicyScreen(model: SelectDMPolicyModel(apiClient: apiClient,
                                                        contactsStore: SelectFixedContactsStore(access: .authorized),
                                                        userID: "@alice:select.test",
                                                        userDefaults: UserDefaults(suiteName: "previews") ?? .standard,
                                                        policy: .sharedGroups))
    }
}
