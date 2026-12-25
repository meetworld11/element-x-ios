//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The Select settings: profile, privacy, notifications, security, the terms, signing out and
/// deleting the account. No upstream account deactivation (AC-C20).
struct SelectSettingsScreen: View {
    @Environment(\.openURL) private var openURL
    @Bindable var context: SettingsScreenViewModel.Context
    let runtime: SelectRuntime
    let termsURL: URL
    var deletedAccount = SelectDeletedAccount()
    
    /// The backend profile before it loads, for previews.
    var initialProfile: SelectProfile?
    
    @State private var loadedProfile: SelectProfile?
    @State private var sheet: Sheet?
    
    enum Sheet: Identifiable {
        case deleteAccount
        
        var id: Self {
            self
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SelectNavigationBar(style: .title(SL10n.screenSelectTabSettings, action: nil))
            ScrollView {
                VStack(spacing: Spacing.s20) {
                    profile
                    VStack(spacing: 0) {
                        row(SL10n.screenSelectSettingsPrivacy, icon: .handPalm, tint: .blue, identifier: SelectA11yIdentifiers.settingsDMPolicy) { context.send(viewAction: .moderationAndSafety) }
                        row(SL10n.screenSelectSettingsNotifications, icon: .bell, tint: .pink) { context.send(viewAction: .notifications) }
                        row(SL10n.screenSelectSettingsSecurity, icon: .shieldCheck, tint: .green, detail: SL10n.screenSelectSettingsSecurityDetails) { context.send(viewAction: .secureBackup) }
                    }
                    .selectCard()
                    VStack(spacing: 0) {
                        row(SL10n.screenSelectMyRequestsTitle, icon: .userPlus, tint: .purple, identifier: SelectA11yIdentifiers.myRequests) { runtime.openMyRequests?() }
                        row(SL10n.actionSelectTerms, icon: .fileText, tint: .orange) { openURL(termsURL) }
                        row(SL10n.screenSelectSettingsAbout, icon: .info, tint: .grey) { context.send(viewAction: .about) }
                    }
                    .selectCard()
                    VStack(spacing: 0) {
                        SelectListRow(title: SL10n.actionSelectSignOut, style: .danger) { context.send(viewAction: .logout) }
                            .accessibilityIdentifier(SelectA11yIdentifiers.settingsLogout)
                        SelectListRow(title: SL10n.actionSelectDeleteAccount, style: .danger) { sheet = .deleteAccount }
                            .accessibilityIdentifier(SelectA11yIdentifiers.settingsDeleteAccount)
                    }
                    .selectCard()
                }
                .padding(.horizontal, Spacing.s16)
                .padding(.vertical, Spacing.s8)
            }
        }
        .background(Color.select.bgGrouped)
        // Only for the back button of the sections: the title on the screen is the one above.
        .navigationTitle(SL10n.screenSelectTabSettings)
        // A large title of the hidden bar would still take part in the scroll and jerk its return.
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .navigationBar)
        .task { await loadProfile() }
        .sheet(item: $sheet) { sheet in
            if let session = runtime.sessionContext {
                switch sheet {
                case .deleteAccount:
                    SelectDeleteAccountScreen(apiClient: session.apiClient, userID: session.userID) {
                        self.sheet = nil
                        // The token is gone with the account: sign out locally, without the questions of «Выйти».
                        deletedAccount.userID = session.userID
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
                                  mediaProvider: context.mediaProvider, width: 56, height: 56)
                VStack(alignment: .leading, spacing: Spacing.s4) {
                    Text(context.viewState.userProfile.displayName ?? context.viewState.userProfile.id)
                        .font(.select.titleSection)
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
    
    private func row(_ title: String, icon: SelectIcon, tint: SelectTint, detail: String? = nil, identifier: String? = nil, action: @escaping () -> Void) -> some View {
        SelectListRow(title: title, icon: icon, tint: tint, accessory: detail.map { .detail($0) } ?? .chevron, action: action)
            .accessibilityIdentifier(identifier ?? "")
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
                if let viewModel, !isDeleting {
                    SelectReauthCodeScreen(context: viewModel.context)
                } else {
                    ProgressView()
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    SelectHeaderButton(title: SL10n.actionSelectCancel) { dismiss() }
                        .disabled(isDeleting)
                }
            }
            .alert(SL10n.screenSelectGroupManagementFailed, isPresented: .constant(model?.hasFailed == true)) {
                Button(SL10n.actionSelectDone) { dismiss() }
            }
        }
        .interactiveDismissDisabled(isDeleting)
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
    
    private var isDeleting: Bool {
        model?.isDeleting == true
    }
}

/// `DELETE /me` with the code from the reauthentication.
@Observable
final class SelectDeleteAccountModel {
    /// Stays so once the account is gone: there's nothing to go back to.
    private(set) var isDeleting = false
    private(set) var hasFailed = false
    @ObservationIgnored private let apiClient: SelectAPIClientProtocol
    
    init(apiClient: SelectAPIClientProtocol) {
        self.apiClient = apiClient
    }
    
    /// Whether the account is gone; the caller then signs out locally.
    func delete(reauthCode: String) async -> Bool {
        guard !reauthCode.isEmpty, !isDeleting else { return false }
        isDeleting = true
        // In a task of its own: cancelling the caller would lose the answer of a server that has already deleted the account.
        let request = Task { await apiClient.deleteMe(reauthCode: reauthCode) }
        switch await request.value {
        case .success:
            return true
        case .failure(let error):
            MXLog.error("Failed deleting the account: \(error)")
            isDeleting = false
            hasFailed = true
            return false
        }
    }
}

// MARK: - Previews

struct SelectSettingsScreen_Previews: PreviewProvider, TestablePreview {
    static let profile = SelectProfile(userID: "@anna:select.test", phone: "+79165550418", nick: "anna_smirnova", cityID: "moscow",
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
            SelectSettingsScreen(context: viewModel.context, runtime: runtime, termsURL: SelectLinks(serverName: "select.test").terms, initialProfile: profile)
        }
        .snapshotPreferences(expect: viewModel.context.observe(\.viewState.userProfile).map { $0.displayName != nil })
    }
}
