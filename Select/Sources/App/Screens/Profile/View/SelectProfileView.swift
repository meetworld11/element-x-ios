//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Someone's profile (Figma «Профиль пользователя» 1:824, 2041:248, 1:3720): photo, name, nick, phone and platform
/// role from the backend, then «Написать», «Пожаловаться», «Заблокировать». The birth date is never shown (AC-C12),
/// the shared groups aren't in the backend's answer.
struct SelectProfileView: View {
    let userID: String
    let name: String
    let avatarURL: URL?
    let mediaProvider: MediaProviderProtocol?
    let isOwnProfile: Bool
    /// `nil` where the screen can't block.
    let isBlocked: Bool?
    let runtime: SelectRuntime
    var onBlock: () -> Void = { }
    var onUnblock: () -> Void = { }
    /// The backend profile before it loads, for previews.
    var initialProfile: SelectProfile?
    
    @State private var loadedProfile: SelectProfile?
    @State private var reportTarget: SelectReportTarget?
    @State private var isConfirmingBlock = false
    @State private var isOpeningChat = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.s24) {
                if isBlocked == true {
                    blockedBanner
                }
                header
                if !isOwnProfile {
                    actions
                }
            }
            .padding(.horizontal, Spacing.s20)
            .padding(.top, Spacing.s8)
            .padding(.bottom, Spacing.s16)
        }
        .background(Color.select.bgScreen)
        .navigationBarTitleDisplayMode(.inline)
        .task { await loadProfile() }
        .selectSheet(item: $reportTarget) { target in
            if let apiClient = runtime.sessionContext?.apiClient {
                SelectReportSheet(model: SelectReportModel(target: target, apiClient: apiClient))
            }
        }
        .selectSheet(isPresented: $isConfirmingBlock) {
            SelectBlockProfileSheet(name: name) {
                isConfirmingBlock = false
                onBlock()
            } onCancel: {
                isConfirmingBlock = false
            }
        }
    }
    
    private var profile: SelectProfile? {
        loadedProfile ?? initialProfile
    }
    
    private var blockedBanner: some View {
        HStack(spacing: Spacing.s12) {
            SelectIconView(.prohibit, size: 20, relativeTo: .subheadline)
            Text(SL10n.screenSelectProfileBlockedBanner)
                .font(.select.bodySecondaryMedium)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(.select.danger)
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s12)
        .background(Color.select.danger.opacity(0.1), in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .accessibilityElement(children: .combine)
    }
    
    private var header: some View {
        SelectPersonHeader(avatarURL: avatarURL, name: name, mediaProvider: mediaProvider) {
            if let profile {
                Text("@\(profile.nick)")
                    .foregroundStyle(.select.textSecondary)
                Text(SelectPhoneNumber.display(e164: profile.phone))
                    .foregroundStyle(.select.textPrimary)
                    .accessibilityIdentifier(SelectA11yIdentifiers.profilePhone)
                SelectRoleBadge(role: profile.role.badge, isNeutral: true)
                    .padding(.top, Spacing.s6)
            }
        }
    }
    
    private var actions: some View {
        VStack(alignment: .leading, spacing: Spacing.s32) {
            SelectButtonRow {
                // Grey for a blocked person (1:3720), the pale accent for one who limits messages (2041:248).
                SelectActionTile(title: SL10n.actionSelectWrite, icon: .chatCircleTextFill, kind: isBlocked == true ? .regular : .prominent) { writePrivately() }
                    .disabled(profile?.canMessage == false || isBlocked == true || isOpeningChat)
                SelectActionTile(title: SL10n.actionSelectReport, icon: .flag) {
                    reportTarget = SelectReportTarget(targetUserID: userID, name: name)
                }
                if let isBlocked {
                    if isBlocked {
                        SelectActionTile(title: SL10n.actionSelectUnblock, icon: .lockSimpleOpen, kind: .accent, action: onUnblock)
                    } else {
                        SelectActionTile(title: SL10n.actionSelectBlock, icon: .prohibit, kind: .danger) { isConfirmingBlock = true }
                    }
                }
            }
            if profile?.canMessage == false {
                Text(SL10n.screenSelectProfileMessagesRestricted)
                    .font(.select.captionMedium)
                    .foregroundStyle(.select.textSecondary)
                    .padding(.horizontal, Spacing.s4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private func loadProfile() async {
        guard let apiClient = runtime.sessionContext?.apiClient else { return }
        if case let .success(profile) = await apiClient.profile(userID: userID) {
            loadedProfile = profile
        }
    }
    
    private func writePrivately() {
        guard !isOpeningChat, let directChats = runtime.sessionContext?.directChats else { return }
        isOpeningChat = true
        Task {
            defer { isOpeningChat = false }
            if let roomID = await directChats.findOrCreateRoom(with: userID) {
                runtime.openRoute?(.room(roomID: roomID, via: []))
            }
        }
    }
}

/// The photo, the name and the details below, centred: a profile and a direct chat's details.
struct SelectPersonHeader<Details: View>: View {
    let avatarURL: URL?
    let name: String
    let mediaProvider: MediaProviderProtocol?
    @ViewBuilder let details: Details
    
    var body: some View {
        VStack(spacing: Spacing.s6) {
            SelectRemoteImage(url: avatarURL, name: name, mediaProvider: mediaProvider, width: 128, height: 128)
                .padding(.bottom, Spacing.s10)
            SelectScreenTitle(title: name)
            VStack(spacing: Spacing.s8) {
                details
                    .font(.select.bodySecondary)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }
}

/// Confirms blocking someone (Figma «Профиль: подтверждение блокировки» 1:3781). Promises only what Matrix does: it hides
/// the person's messages.
struct SelectBlockProfileSheet: View {
    let name: String
    let onBlock: () -> Void
    let onCancel: () -> Void
    
    var body: some View {
        SelectBottomSheet(title: SL10n.screenSelectProfileBlockTitle(name), message: SL10n.screenSelectProfileBlockMessage, isCentered: true) {
            VStack(spacing: Spacing.s8) {
                Button(SL10n.actionSelectBlock, action: onBlock)
                    .buttonStyle(.select(.danger, size: .medium, fillsWidth: true))
                    .accessibilityIdentifier(SelectA11yIdentifiers.profileBlockConfirm)
                Button(SL10n.actionSelectCancel, action: onCancel)
                    .buttonStyle(.select(.secondary, size: .medium, fillsWidth: true))
            }
            .padding(.top, Spacing.s8)
        }
    }
}

// MARK: - Previews

struct SelectProfileView_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        screen(canMessage: true)
            .previewDisplayName("Profile")
        screen(canMessage: false)
            .previewDisplayName("Messages restricted")
        screen(canMessage: true, role: .model, isBlocked: true)
            .previewDisplayName("Blocked")
        SelectBlockProfileSheet(name: "Ольга Соколова", onBlock: { }, onCancel: { })
            .previewLayout(.sizeThatFits)
            .previewDisplayName("Block")
    }
    
    static func screen(canMessage: Bool, role: SelectPlatformRole = .admin, isBlocked: Bool = false) -> some View {
        let profile = SelectProfile(userID: "@olga:select.test", phone: "+79165550127", nick: "olga_sokol", cityID: "moscow",
                                    role: role, status: .active, canMessage: canMessage)
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.profileUserIDReturnValue = .success(profile)
        let runtime = SelectRuntime()
        runtime.startSession(SelectSessionContext(userID: "@alice:select.test", apiClient: apiClient))
        return NavigationStack {
            SelectProfileView(userID: profile.userID, name: "Ольга Соколова", avatarURL: .mockMXCUserAvatar, mediaProvider: MediaProviderMock(.init()),
                              isOwnProfile: false, isBlocked: isBlocked, runtime: runtime, initialProfile: profile)
        }
    }
}
