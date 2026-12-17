//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Replaces the upstream `ModerationAndSafetySettingsScreen` (Figma «Приватность» 1:1655): who can message me and the
/// blocked people. The contact sync and «Кто может найти меня» aren't in v1.
struct SelectPrivacyScreen: View {
    let context: ModerationAndSafetySettingsScreenViewModel.Context
    /// The screen's own: the coordinator makes a new one on each of its updates.
    @State var policyModel: SelectDMPolicyModel
    /// Without it the blocked people open on the upstream screen.
    @State var blockedUsers: SelectBlockedUsersModel?
    /// Loads the photos: the upstream context has none.
    var mediaProvider: MediaProviderProtocol?
    
    var body: some View {
        SelectNestedScreen(parentTitle: SL10n.screenSelectTabSettings, title: SL10n.screenSelectSettingsPrivacy) {
            SelectSectionHeader(title: SL10n.screenSelectSettingsDmPolicy)
            VStack(spacing: 0) {
                option(.everyone, title: SL10n.screenSelectDmPolicyEveryone)
                option(.sharedGroups, title: SL10n.screenSelectDmPolicySharedGroups)
                option(.contacts, title: SL10n.screenSelectDmPolicyContacts)
            }
            .selectCard()
            // Not in Figma: says what «Только контакты» sends before it's chosen.
            Text(SL10n.screenSelectDmPolicyFootnote)
                .font(.select.captionMedium)
                .foregroundStyle(.select.textSecondary)
                .padding(.horizontal, Spacing.s4)
            
            if let blockedUsers {
                if !blockedUsers.userIDs.isEmpty {
                    SelectSectionHeader(title: SL10n.screenSelectSettingsBlocked)
                    SelectCardRows(data: blockedUsers.userIDs, id: \.self) { userID in
                        SelectBlockedUserRow(userID: userID, blockedUsers: blockedUsers, mediaProvider: mediaProvider)
                    }
                }
            } else if context.viewState.showBlockedUsers {
                SelectListRow(title: SL10n.screenSelectSettingsBlocked, accessory: .chevron, minHeight: 48) {
                    context.send(viewAction: .blockedUsers)
                }
                .selectCard()
            }
        }
        .alert(SL10n.screenSelectGroupManagementFailed, isPresented: hasFailed) {
            Button(SL10n.actionSelectDone) { }
        }
        .task { await policyModel.load() }
        .task(id: blockedUsers?.userIDs) { await blockedUsers?.loadProfiles() }
    }
    
    private func option(_ policy: SelectDMPolicy, title: String) -> some View {
        SelectListRow(title: title, accessory: .radio(isSelected: policyModel.policy == policy), minHeight: 48) {
            Task { await policyModel.select(policy) }
        }
    }
    
    private var hasFailed: Binding<Bool> {
        Binding { policyModel.hasFailed || blockedUsers?.hasFailed == true } set: { _ in
            policyModel.dismissFailure()
            blockedUsers?.dismissFailure()
        }
    }
}

private struct SelectBlockedUserRow: View {
    // Read here, not in the screen: a scroll view's content doesn't follow a change of the screen's environment.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let userID: String
    let blockedUsers: SelectBlockedUsersModel
    let mediaProvider: MediaProviderProtocol?
    
    private var name: String {
        blockedUsers.name(of: userID)
    }
    
    var body: some View {
        // The button goes under the name at the accessibility sizes.
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s8)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
        layout {
            HStack(spacing: Spacing.s12) {
                SelectRemoteImage(url: blockedUsers.avatarURL(of: userID), name: name, mediaProvider: mediaProvider, width: 44, height: 44)
                Text(name)
                    .font(.select.body)
                    .foregroundStyle(.select.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            Button { Task { await blockedUsers.unblock(userID) } } label: {
                Text(SL10n.actionSelectUnblock)
                    .font(.select.bodySecondaryEmphasis)
                    .foregroundStyle(.select.accent)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .fixedSize(horizontal: !dynamicTypeSize.isAccessibilitySize, vertical: false)
            .disabled(blockedUsers.unblockingUserID != nil)
            .accessibilityLabel(SL10n.a11ySelectUnblock(name))
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s12)
    }
}

// MARK: - Previews

struct SelectPrivacyScreen_Previews: PreviewProvider, TestablePreview {
    static let people = [UserProfile(userID: "@denis:select.test", displayName: "Денис Орлов", avatarURL: .mockMXCUserAvatar),
                         UserProfile(userID: "@vitaly:select.test", displayName: "Виталий Зуев", avatarURL: .mockMXCUserAvatar)]
    static let viewModel = makeViewModel(blockedUserIDs: people.map(\.id))
    static let nobodyBlockedViewModel = makeViewModel(blockedUserIDs: [])
    
    static var previews: some View {
        screen(viewModel, blocked: people)
            .previewDisplayName("Privacy")
        screen(nobodyBlockedViewModel, policy: .contacts, blocked: [])
            .previewDisplayName("Nobody blocked")
    }
    
    static func screen(_ viewModel: ModerationAndSafetySettingsScreenViewModel, policy: SelectDMPolicy = .sharedGroups, blocked: [UserProfile]) -> some View {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.dmPolicyReturnValue = .success(policy)
        return NavigationStack {
            SelectPrivacyScreen(context: viewModel.context,
                                policyModel: SelectDMPolicyModel(apiClient: apiClient,
                                                                 contactsStore: SelectFixedContactsStore(access: .authorized),
                                                                 userID: "@alice:select.test",
                                                                 userDefaults: UserDefaults(suiteName: "previews") ?? .standard,
                                                                 policy: policy),
                                blockedUsers: SelectBlockedUsersModel(blockedUsers: SelectBlockedUsers(clientProxy: makeClientProxy(blockedUserIDs: blocked.map(\.id))),
                                                                      userProfiles: SelectUserProfiles(profiles: blocked)),
                                mediaProvider: MediaProviderMock(.init()))
        }
    }
    
    static func makeViewModel(blockedUserIDs: [String]) -> ModerationAndSafetySettingsScreenViewModel {
        ModerationAndSafetySettingsScreenViewModel(userSession: UserSessionMock(.init(clientProxy: makeClientProxy(blockedUserIDs: blockedUserIDs))),
                                                   userIndicatorController: UserIndicatorControllerMock())
    }
    
    static func makeClientProxy(blockedUserIDs: [String]) -> ClientProxyMock {
        let clientProxy = ClientProxyMock(.init(userID: "@alice:select.test"))
        clientProxy.ignoredUsersPublisher = .init(blockedUserIDs)
        return clientProxy
    }
}
