//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Someone's profile: photo, name, nick, phone and platform role from the backend, then «Написать» and «Пожаловаться», and
/// «Заблокировать» in a card of its own. The birth date is never shown (AC-C12), the shared groups aren't in the backend's answer.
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
                header
                if !isOwnProfile {
                    actions
                    if let isBlocked {
                        blockRow(isBlocked: isBlocked)
                    }
                }
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.top, Spacing.s8)
            .padding(.bottom, Spacing.s16)
        }
        .background(Color.select.bgGrouped)
        .navigationBarTitleDisplayMode(.inline)
        .task { await loadProfile() }
        .selectSheet(item: $reportTarget, background: .select.bgGrouped) { target in
            if let apiClient = runtime.sessionContext?.apiClient {
                SelectReportSheet(model: SelectReportModel(target: target, apiClient: apiClient))
            }
        }
        .selectBlockConfirmation(name: name, isPresented: $isConfirmingBlock, onBlock: onBlock)
    }
    
    private var profile: SelectProfile? {
        loadedProfile ?? initialProfile
    }
    
    private var header: some View {
        SelectPersonHeader(avatarURL: avatarURL, name: name, mediaProvider: mediaProvider) {
            if let profile {
                Text("@\(profile.nick)")
                    .foregroundStyle(.select.textSecondary)
                Text(SelectPhoneNumber.display(e164: profile.phone))
                    .foregroundStyle(.select.textPrimary)
                    .accessibilityIdentifier(SelectA11yIdentifiers.profilePhone)
                SelectRoleBadge(role: profile.role.badge)
                    .padding(.top, Spacing.s6)
            }
        }
    }
    
    private var actions: some View {
        VStack(spacing: Spacing.s8) {
            SelectButtonRow {
                SelectActionTile(title: SL10n.actionSelectWrite, icon: .chatCircleTextFill, kind: .prominent) { writePrivately() }
                    .disabled(cantWriteReason != nil || isOpeningChat)
                SelectActionTile(title: SL10n.actionSelectReport, icon: .flag) {
                    reportTarget = SelectReportTarget(targetUserID: userID, name: name)
                }
            }
            if let cantWriteReason {
                Text(cantWriteReason)
                    .font(.select.caption)
                    .foregroundStyle(.select.textSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, Spacing.s16)
            }
        }
    }
    
    private var cantWriteReason: String? {
        if isBlocked == true {
            SL10n.screenSelectProfileBlockedBanner
        } else if profile?.canMessage == false {
            SL10n.screenSelectProfileMessagesRestricted(name)
        } else {
            nil
        }
    }
    
    private func blockRow(isBlocked: Bool) -> some View {
        SelectListRow(title: isBlocked ? SL10n.actionSelectUnblock : SL10n.actionSelectBlock, style: isBlocked ? .accent : .danger) {
            if isBlocked {
                onUnblock()
            } else {
                isConfirmingBlock = true
            }
        }
        .selectCard()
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
            SelectRemoteImage(url: avatarURL, name: name, mediaProvider: mediaProvider, width: 112, height: 112)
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

extension View {
    /// Confirms blocking someone. Promises only what Matrix does: it hides the person's messages.
    func selectBlockConfirmation(name: String, isPresented: Binding<Bool>, onBlock: @escaping () -> Void) -> some View {
        selectConfirmation(SL10n.screenSelectProfileBlockTitle(name),
                           isPresented: isPresented,
                           message: SL10n.screenSelectProfileBlockMessage,
                           actionTitle: SL10n.actionSelectBlock,
                           actionIdentifier: SelectA11yIdentifiers.profileBlockConfirm,
                           action: onBlock)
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
