//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Someone's profile (Figma «Профиль пользователя»): photo, name, nick, phone and platform role from the
/// backend, then «Написать», «Пожаловаться», «Заблокировать». The birth date is never shown (AC-C12).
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
    
    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.s16) {
                header
                if !isOwnProfile {
                    actions
                }
            }
            .padding(Spacing.s16)
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .task { await loadProfile() }
        .sheet(item: $reportTarget) { target in
            if let apiClient = runtime.sessionContext?.apiClient {
                SelectReportSheet(model: SelectReportModel(target: target, apiClient: apiClient))
            }
        }
        .confirmationDialog(SL10n.screenSelectProfileBlockTitle(name), isPresented: $isConfirmingBlock, titleVisibility: .visible) {
            Button(SL10n.actionSelectBlock, role: .destructive, action: onBlock)
        } message: {
            Text(SL10n.screenSelectProfileBlockMessage)
        }
    }
    
    private var profile: SelectProfile? {
        loadedProfile ?? initialProfile
    }
    
    private var header: some View {
        VStack(spacing: Spacing.s8) {
            LoadableAvatarImage(url: avatarURL, name: name, contentID: userID, avatarSize: .user(on: .memberDetails), mediaProvider: mediaProvider)
                .accessibilityHidden(true)
                .padding(.bottom, Spacing.s8)
            Text(name)
                .font(.select.titleLarge)
                .foregroundStyle(.select.textPrimary)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            if let profile {
                Text("@\(profile.nick)")
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textSecondary)
                Text(profile.phone)
                    .font(.select.body)
                    .foregroundStyle(.select.textPrimary)
                    .accessibilityIdentifier(SelectA11yIdentifiers.profilePhone)
                SelectRoleBadge(role: profile.role.badge)
            }
        }
        .frame(maxWidth: .infinity)
    }
    
    private var actions: some View {
        VStack(spacing: Spacing.s12) {
            HStack(spacing: Spacing.s8) {
                if profile?.canMessage != false {
                    tile(SL10n.actionSelectWrite, systemImage: "message.fill", isProminent: true) { writePrivately() }
                }
                tile(SL10n.actionSelectReport, systemImage: "flag") {
                    reportTarget = SelectReportTarget(targetUserID: userID)
                }
                if let isBlocked {
                    if isBlocked {
                        tile(SL10n.actionSelectUnblock, systemImage: "nosign", action: onUnblock)
                    } else {
                        tile(SL10n.actionSelectBlock, systemImage: "nosign", isDanger: true) { isConfirmingBlock = true }
                    }
                }
            }
            if profile?.canMessage == false {
                Text(SL10n.screenSelectProfileMessagesRestricted)
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textSecondary)
                    .frame(maxWidth: .infinity)
            }
        }
    }
    
    private func tile(_ title: String, systemImage: String, isProminent: Bool = false, isDanger: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: Spacing.s4) {
                Image(systemName: systemImage)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.select.captionEmphasis)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(isProminent ? Color.select.textOnAccent : isDanger ? Color.select.danger : Color.select.textPrimary)
            .frame(maxWidth: .infinity, minHeight: 64)
            .background(isProminent ? Color.select.accent : Color.select.bgSecondary, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        }
        .buttonStyle(.plain)
    }
    
    private func loadProfile() async {
        guard let apiClient = runtime.sessionContext?.apiClient else { return }
        if case let .success(profile) = await apiClient.profile(userID: userID) {
            loadedProfile = profile
        }
    }
    
    private func writePrivately() {
        guard let directChats = runtime.sessionContext?.directChats else { return }
        Task {
            if let roomID = await directChats.roomID(with: userID) {
                runtime.openRoute?(.room(roomID: roomID, via: []))
            }
        }
    }
}

// MARK: - Previews

struct SelectProfileView_Previews: PreviewProvider, TestablePreview {
    static let runtime: SelectRuntime = {
        let runtime = SelectRuntime()
        runtime.startSession(SelectSessionContext(userID: "@alice:select.test", apiClient: SelectAPIClientMock(.existingUser)))
        return runtime
    }()
    
    static var previews: some View {
        NavigationStack {
            SelectProfileView(userID: "@olga:select.test", name: "Ольга Соколова", avatarURL: nil, mediaProvider: nil,
                              isOwnProfile: false, isBlocked: false, runtime: runtime,
                              initialProfile: SelectProfile(userID: "@olga:select.test", phone: "+7 916 555-01-27", nick: "olga_sokol", cityID: "moscow",
                                                            role: .admin, status: .active, canMessage: true))
        }
    }
}
