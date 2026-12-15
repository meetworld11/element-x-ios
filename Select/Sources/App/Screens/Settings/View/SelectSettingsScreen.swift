//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The Select settings (Figma «Настройки»): profile, privacy, requests, notifications, security, blocked users,
/// signing out and deleting the account. No upstream account deactivation (AC-C20).
struct SelectSettingsScreen: View {
    @Bindable var context: SettingsScreenViewModel.Context
    let runtime: SelectRuntime
    let contactsStore: SelectContactsStoreProtocol
    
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
            VStack(spacing: Spacing.s16) {
                profile
                section {
                    row(SL10n.screenSelectSettingsDmPolicy, icon: .chatCircleText, identifier: SelectA11yIdentifiers.settingsDMPolicy) { sheet = .dmPolicy }
                    row(SL10n.screenSelectMyRequestsTitle, icon: .userPlus) { sheet = .myRequests }
                    row(SL10n.screenSelectSettingsNotifications, icon: .bell) { context.send(viewAction: .notifications) }
                    row(SL10n.screenSelectSettingsSecurity, icon: .shieldCheck) { context.send(viewAction: .secureBackup) }
                    row(SL10n.screenSelectSettingsBlocked, icon: .lock) { context.send(viewAction: .moderationAndSafety) }
                    row(SL10n.screenSelectSettingsAbout, icon: .question) { context.send(viewAction: .about) }
                }
                section {
                    SelectListRow(title: SL10n.actionSelectSignOut, style: .danger) { context.send(viewAction: .logout) }
                        .accessibilityIdentifier(SelectA11yIdentifiers.settingsLogout)
                    SelectListRow(title: SL10n.actionSelectDeleteAccount, style: .danger) { sheet = .deleteAccount }
                        .accessibilityIdentifier(SelectA11yIdentifiers.settingsDeleteAccount)
                }
            }
            .padding(Spacing.s16)
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .navigationTitle(SL10n.screenSelectTabSettings)
        .navigationBarTitleDisplayMode(.large)
        .sheet(item: $sheet) { sheet in
            if let session = runtime.sessionContext {
                switch sheet {
                case .dmPolicy:
                    SelectDMPolicyScreen(model: SelectDMPolicyModel(apiClient: session.apiClient, contactsStore: contactsStore, userID: session.userID))
                case .myRequests:
                    NavigationStack {
                        SelectMyRequestsScreen(apiClient: session.apiClient) { group in
                            self.sheet = nil
                            runtime.knownGroups[group.roomID] = group
                            runtime.openRoute?(.room(roomID: group.roomID, via: []))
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
            HStack(spacing: Spacing.s12) {
                LoadableAvatarImage(url: context.viewState.userProfile.avatarURL,
                                    name: context.viewState.userProfile.displayName,
                                    contentID: context.viewState.userProfile.id,
                                    avatarSize: .user(on: .settings),
                                    mediaProvider: context.mediaProvider)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Spacing.s4 / 2) {
                    Text(context.viewState.userProfile.displayName ?? context.viewState.userProfile.id)
                        .font(.select.bodyEmphasis)
                        .foregroundStyle(.select.textPrimary)
                    Text(SL10n.screenSelectSettingsEditProfile)
                        .font(.select.caption)
                        .foregroundStyle(.select.textSecondary)
                }
                Spacer()
                SelectIconView(.caretRight, size: 16)
                    .foregroundStyle(.select.textSecondary)
            }
            .padding(Spacing.s16)
            .background(.select.bgCard, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        }
        .buttonStyle(.plain)
    }
    
    private func section(@ViewBuilder _ content: () -> some View) -> some View {
        VStack(spacing: 0, content: content)
            .background(.select.bgCard, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }
    
    private func row(_ title: String, icon: SelectIcon, identifier: String? = nil, action: @escaping () -> Void) -> some View {
        SelectListRow(title: title, icon: icon, accessory: .chevron, action: action)
            .accessibilityIdentifier(identifier ?? "")
    }
}

/// «Кто может писать мне».
struct SelectDMPolicyScreen: View {
    @Environment(\.dismiss) private var dismiss
    let model: SelectDMPolicyModel
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s12) {
                    VStack(spacing: 0) {
                        option(.everyone, title: SL10n.screenSelectDmPolicyEveryone)
                        option(.sharedGroups, title: SL10n.screenSelectDmPolicySharedGroups)
                        option(.contacts, title: SL10n.screenSelectDmPolicyContacts)
                    }
                    .background(.select.bgCard, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                    Text(SL10n.screenSelectDmPolicyFootnote)
                        .font(.select.caption)
                        .foregroundStyle(.select.textSecondary)
                }
                .padding(Spacing.s16)
            }
            .background(Color.select.bgScreen.ignoresSafeArea())
            .navigationTitle(SL10n.screenSelectSettingsDmPolicy)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(SL10n.actionSelectDone) { dismiss() }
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
                    Button(SL10n.actionSelectCancel) { dismiss() }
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

struct SelectDMPolicyScreen_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        SelectDMPolicyScreen(model: SelectDMPolicyModel(apiClient: SelectAPIClientMock(.existingUser),
                                                        contactsStore: SelectFixedContactsStore(access: .authorized),
                                                        userID: "@alice:select.test",
                                                        userDefaults: UserDefaults(suiteName: "previews") ?? .standard))
    }
}
