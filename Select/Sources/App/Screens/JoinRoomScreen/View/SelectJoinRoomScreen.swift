//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The upstream join screen in the Select way.
///
/// - A direct chat from a stranger, or a group the bot let the user into, opens straight away (§3.2):
///   «Открываем чат…» while the invite is accepted, no «Принять / Отклонить»; the group shows «Вступаем…» on its button.
/// - A Select group shows its backend details and the user's status: «Вступить», «Отправить запрос» with a message to
///   the admin, the pending request, or the rejection with when asking again is possible (AC-C18).
/// - Anything else keeps the upstream screen.
struct SelectJoinRoomScreen: View {
    @ObservedObject var context: JoinRoomScreenViewModel.Context
    let original: JoinRoomScreen
    let runtime: SelectRuntime
    let model: SelectJoinRoomModel
    
    @State private var hasLookedUpGroup = false
    /// The chat's name outlives its inviter: upstream drops the inviter as soon as the user is in.
    @State private var lastName: String?
    @State private var lastAvatarURL: URL?
    /// The last mode other than `.loading`.
    @State private var settledMode: JoinRoomScreenMode?
    
    var body: some View {
        Group {
            if let group = model.group, mode != .loading, !model.isAutomatic || !model.hasFailed {
                SelectGroupPreview(context: context, model: group, runtime: runtime, isJoining: model.isAutomatic)
            } else if mode == .loading || model.isAutomatic || isLookingUpGroup {
                if model.hasFailed {
                    failure
                } else {
                    opening
                }
            } else {
                original
            }
        }
        .onChange(of: Self.name(in: context.viewState), initial: true) { _, name in
            lastName = name ?? lastName
        }
        .onChange(of: avatarURL, initial: true) { _, avatarURL in
            lastAvatarURL = avatarURL ?? lastAvatarURL
        }
        .task(id: AutomaticJoinID(mode: mode, isAutomatic: model.isAutomatic, retryCount: model.retryCount)) {
            await model.joinAutomatically()
        }
        .task(id: mode) {
            await loadGroup()
            await refreshGroup()
        }
        .task(id: isRequestWaiting) {
            if isRequestWaiting {
                await model.group?.waitForAnswer()
            }
        }
    }
    
    /// An invite becomes automatic once its group is found, with the mode the same.
    private struct AutomaticJoinID: Equatable {
        let mode: JoinRoomScreenMode
        let isAutomatic: Bool
        let retryCount: Int
    }
    
    /// Whose chat opens; only the progress until that is known.
    private var opening: some View {
        VStack(spacing: Spacing.s8) {
            if let name {
                SelectRemoteImage(url: lastAvatarURL, name: name, mediaProvider: context.mediaProvider, width: 112, height: 112, isGroup: !isDirectChat)
                    .padding(.bottom, Spacing.s8)
                Text(name)
                    .font(.select.titleSheet)
                    .foregroundStyle(.select.textPrimary)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
            }
            HStack(spacing: Spacing.s8) {
                ProgressView()
                    .controlSize(.small)
                Text(SL10n.screenSelectJoinOpening)
                    .font(.select.body)
                    .foregroundStyle(.select.textSecondary)
            }
            .accessibilityElement(children: .combine)
        }
        .padding(.horizontal, Spacing.s20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.select.bgScreen)
        .alert(item: $context.alertInfo)
        .navigationBarTitleDisplayMode(.inline)
    }
    
    private var failure: some View {
        SelectStatusLayout(icon: .chatCircleText,
                           title: name ?? SL10n.screenSelectJoinFailed,
                           message: name == nil ? "" : SL10n.screenSelectJoinFailed) {
            EmptyView()
        } buttons: {
            Button(SL10n.actionSelectRetry) { model.retry() }
                .buttonStyle(.select(fillsWidth: true))
            Button(SL10n.actionSelectDecline) {
                context.send(viewAction: .declineInvite)
            }
            .buttonStyle(.select(.secondary, fillsWidth: true))
        }
        .alert(item: $context.alertInfo)
        .navigationBarTitleDisplayMode(.inline)
    }
    
    /// `nil` until the name is known.
    private var name: String? {
        model.group?.name ?? Self.name(in: context.viewState) ?? lastName
    }
    
    /// Without a name upstream's title is «Предпросмотр недоступен», so here it's `nil`.
    static func name(in viewState: JoinRoomScreenViewState) -> String? {
        guard viewState.mode != .loading, let details = viewState.roomDetails else { return nil }
        let isFromInviter = viewState.mode == .invited(isDM: true) && details.inviter != nil
        return isFromInviter ? viewState.title : details.name
    }
    
    /// Hidden with the invites' avatars, as upstream does.
    private var avatarURL: URL? {
        guard !context.viewState.shouldHideAvatars, let details = context.viewState.roomDetails else { return nil }
        return isDirectChat ? details.inviter?.avatarURL : details.avatar?.selectURL
    }
    
    private var isDirectChat: Bool {
        context.viewState.roomDetails?.isDirect == true
    }
    
    private var mode: JoinRoomScreenMode {
        context.viewState.mode
    }
    
    private var roomID: String {
        context.viewState.roomID
    }
    
    private var isRequestWaiting: Bool {
        mode == .knocked && model.group != nil
    }
    
    /// A group the lists haven't met, from a push or a link, is searched in the catalogue by its name.
    private var isLookingUpGroup: Bool {
        model.group == nil && !hasLookedUpGroup && runtime.sessionContext != nil && groupName != nil
    }
    
    /// `nil` for a direct chat and until the room's details load.
    private var groupName: String? {
        mode == .loading || mode == .invited(isDM: true) ? nil : context.viewState.roomDetails?.name
    }
    
    private func loadGroup() async {
        guard model.group == nil, let session = runtime.sessionContext else { return }
        if runtime.knownGroups[roomID] == nil, let groupName {
            await SelectRoomModel(roomID: roomID, runtime: runtime).loadGroup(named: groupName)
            guard !Task.isCancelled else { return }
            hasLookedUpGroup = true
        }
        guard let summary = runtime.knownGroups[roomID] else { return }
        let group = SelectGroupPreviewModel(summary: summary, apiClient: session.apiClient, userProfiles: session.userProfiles)
        model.group = group
        // Not a part of this task, which a change of the mode cancels.
        Task { await group.load() }
    }
    
    /// Asks for the group again when the mode changes under the open screen: the admin declined or the server refused.
    private func refreshGroup() async {
        let mode = mode
        guard mode != .loading, !Task.isCancelled else { return }
        let previousMode = settledMode
        settledMode = mode
        if let previousMode, previousMode != mode {
            await model.group?.membershipDidChange(to: mode)
        }
    }
}

/// A Select group before joining: the cover up to the edge of the screen, the description and the admin, then the status
/// and the actions at the bottom.
private struct SelectGroupPreview: View {
    @ObservedObject var context: JoinRoomScreenViewModel.Context
    let model: SelectGroupPreviewModel
    let runtime: SelectRuntime
    /// The admin let the user in: the screen joins by itself.
    var isJoining = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.s16) {
                SelectGroupHero(name: model.name, details: details, coverURL: model.cover, mediaProvider: runtime.sessionContext?.mediaProvider)
                VStack(spacing: Spacing.s12) {
                    // Pinned, the status and the actions would take half the screen at accessibility sizes.
                    if dynamicTypeSize.isAccessibilitySize {
                        status
                    }
                    if let description = model.description {
                        Text(description)
                            .font(.select.body)
                            .foregroundStyle(.select.textPrimary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, Spacing.s16)
                            .padding(.vertical, Spacing.s14)
                            .selectCard()
                    }
                    if let adminName = model.adminName {
                        admin(adminName)
                    }
                    if dynamicTypeSize.isAccessibilitySize {
                        actions
                    }
                }
                .padding(.horizontal, Spacing.s16)
            }
            .padding(.bottom, Spacing.s16)
        }
        .ignoresSafeArea(edges: .top)
        .background(Color.select.bgGrouped)
        .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
        .selectBottomBar(isPresented: !dynamicTypeSize.isAccessibilitySize, topPadding: Spacing.s16) {
            status
            actions
        }
        .alert(item: $context.alertInfo)
        .navigationBarTitleDisplayMode(.inline)
    }
    
    /// «Москва · 128 участников».
    private var details: String {
        [runtime.cityNames[model.cityID], SL10n.screenSelectGroupMembers(model.memberCount)].compactMap(\.self).joined(separator: " · ")
    }
    
    private func admin(_ name: String) -> some View {
        HStack(spacing: Spacing.s12) {
            SelectRemoteImage(url: model.adminAvatarURL, name: name, mediaProvider: runtime.sessionContext?.mediaProvider, width: 44, height: 44)
            VStack(alignment: .leading, spacing: 0) {
                Text(name)
                    .font(.select.body)
                    .foregroundStyle(.select.textPrimary)
                Text(SL10n.screenSelectGroupAdmin)
                    .font(.select.caption)
                    .foregroundStyle(.select.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s8)
        .selectCard()
        .accessibilityElement(children: .combine)
    }
    
    /// A refusal from the backend comes first, see `rejoinText`: upstream may stay at `.knocked` after it.
    private var isWaiting: Bool {
        context.viewState.mode == .knocked || model.myStatus == .knocked
    }
    
    @ViewBuilder
    private var status: some View {
        if isJoining {
            // An open group had no request.
            if model.kind == .closed {
                banner(SL10n.screenSelectGroupRequestApproved, icon: .checkCircle)
            }
        } else if let rejoinText = model.rejoinText {
            banner(rejoinText, title: model.refusalTitle, icon: .prohibit)
        } else if isWaiting {
            banner(SL10n.screenSelectGroupRequestWaiting, icon: .clock)
        }
    }
    
    /// Nothing while asking again isn't possible: the status says when it will be.
    @ViewBuilder
    private var actions: some View {
        if isJoining {
            Button(SL10n.screenSelectGroupJoining) { }
                .buttonStyle(.select(isLoading: true, fillsWidth: true))
                .disabled(true)
        } else if model.rejoinText != nil {
            EmptyView()
        } else if isWaiting {
            Button(SL10n.actionSelectWithdrawRequest) {
                context.send(viewAction: .cancelKnock)
            }
            .buttonStyle(.select(.dangerSecondary, fillsWidth: true))
        } else if model.kind == .open || context.viewState.mode.isInvite {
            Button(SL10n.actionSelectJoin) { send(.join) }
                .buttonStyle(.select(fillsWidth: true))
                .accessibilityIdentifier(SelectA11yIdentifiers.groupJoin)
        } else {
            messageField
            Button(SL10n.actionSelectSendRequest) { send(.knock) }
                .buttonStyle(.select(fillsWidth: true))
                .accessibilityIdentifier(SelectA11yIdentifiers.groupRequest)
        }
    }
    
    private var messageField: some View {
        SelectTextArea(placeholder: SL10n.screenSelectGroupRequestMessage, text: $context.knockMessage, lineLimit: 1...3, fill: .select.bgCard)
    }
    
    /// The state of the user's request; `title` is why it was refused.
    private func banner(_ text: String, title: String? = nil, icon: SelectIcon) -> some View {
        HStack(spacing: Spacing.s10) {
            SelectIconView(icon, size: 20, relativeTo: .subheadline)
                .foregroundStyle(.select.textPrimary)
            VStack(alignment: .leading, spacing: 0) {
                if let title {
                    Text(title)
                        .font(.select.bodySecondaryEmphasis)
                        .foregroundStyle(.select.danger)
                }
                Text(text)
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textPrimary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s12)
        .background(.select.bgCard, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .accessibilityElement(children: .combine)
    }
    
    private func send(_ action: JoinRoomScreenViewAction) {
        let modeBefore = context.viewState.mode
        context.send(viewAction: action)
        Task { await model.didSendJoinAction(modeBefore: modeBefore) { context.viewState.mode } }
    }
}

// MARK: - Previews

struct SelectJoinRoomScreen_Previews: PreviewProvider, TestablePreview {
    static let directChat = JoinRoomScreenPreviewWrapper(mode: .invited(isDM: true))
    static let group = JoinRoomScreenPreviewWrapper(mode: .joinable)
    static let invitedGroup = JoinRoomScreenPreviewWrapper(mode: .invited(isDM: false))
    static let runtime = SelectRuntime()
    static let admin = UserProfile(userID: "@ekaterina:select.test", displayName: "Екатерина Соколова", avatarURL: .mockMXCUserAvatar)
    /// 13:30 in any time zone: asking again is possible from 14:30.
    static let now = Calendar.current.startOfDay(for: Date(timeIntervalSince1970: 1_800_014_400)).addingTimeInterval(13.5 * 3600)
    static let groupRuntime: SelectRuntime = {
        let runtime = SelectRuntime()
        runtime.startSession(SelectSessionContext(userID: "@alice:select.test", apiClient: SelectAPIClientMock(.existingUser), mediaProvider: MediaProviderMock(.init())))
        runtime.cityNames = ["moscow": "Москва"]
        return runtime
    }()
    
    static var previews: some View {
        NavigationStack {
            SelectJoinRoomScreen(context: directChat.viewModel.context,
                                 original: JoinRoomScreen(context: directChat.viewModel.context),
                                 runtime: runtime,
                                 model: SelectJoinRoomModel(context: directChat.viewModel.context,
                                                            autoAction: .init(userID: "@alice:select.test"),
                                                            runtime: runtime))
        }
        .previewDisplayName("Direct chat")
        // The inviter's name becomes the title once the room is known to be a direct chat.
        .snapshotPreferences(expect: directChat.viewModel.context.$viewState.map { $0.mode == .invited(isDM: true) && $0.roomDetails?.inviter != nil })
        
        NavigationStack {
            SelectJoinRoomScreen(context: group.viewModel.context,
                                 original: JoinRoomScreen(context: group.viewModel.context),
                                 runtime: runtime,
                                 model: SelectJoinRoomModel(context: group.viewModel.context,
                                                            autoAction: .init(userID: "@alice:select.test"),
                                                            runtime: runtime))
        }
        .previewDisplayName("Not a Select group")
        .snapshotPreferences(expect: group.viewModel.context.$viewState.map { $0.mode == .joinable && $0.roomDetails != nil })
        
        preview(.none)
            .previewDisplayName("Group")
        preview(.knocked)
            .previewDisplayName("Group requested")
        preview(.rejected)
            .previewDisplayName("Group rejected")
        preview(.rejected, reason: "Нет заполненного профиля")
            .previewDisplayName("Group rejected with reason")
        
        NavigationStack {
            SelectJoinRoomScreen(context: invitedGroup.viewModel.context,
                                 original: JoinRoomScreen(context: invitedGroup.viewModel.context),
                                 runtime: groupRuntime,
                                 model: SelectJoinRoomModel(context: invitedGroup.viewModel.context,
                                                            autoAction: .init(userID: "@alice:select.test"),
                                                            runtime: groupRuntime,
                                                            group: model(.invited)))
        }
        .previewDisplayName("Group joining")
        .snapshotPreferences(expect: invitedGroup.viewModel.context.$viewState.map { $0.mode == .invited(isDM: false) })
    }
    
    static func preview(_ status: SelectMyGroupStatus, reason: String? = nil) -> some View {
        NavigationStack {
            SelectGroupPreview(context: group.viewModel.context, model: model(status, reason: reason), runtime: groupRuntime)
        }
    }
    
    static func model(_ status: SelectMyGroupStatus, reason: String? = nil) -> SelectGroupPreviewModel {
        let summary = SelectGroupSummary(groupID: "closed", roomID: "!closed:select.test", kind: .closed, name: "Ужины в центре", cityID: "moscow",
                                         description: "Ужины и встречи в центре Москвы. Ищем ресторан на вечер, бронируем вместе и делимся находками.",
                                         cover: .mockMXCAvatar, memberCount: 128, myStatus: status)
        let details = SelectGroup(groupID: summary.groupID, roomID: summary.roomID, kind: .closed, name: summary.name, cityID: summary.cityID,
                                  description: summary.description, cover: summary.cover, memberCount: summary.memberCount, myStatus: status,
                                  reason: reason,
                                  rejoinAllowedAt: status == .rejected ? now.addingTimeInterval(3600) : nil,
                                  adminUserID: admin.id)
        return SelectGroupPreviewModel(summary: summary, apiClient: SelectAPIClientMock(.existingUser), userProfiles: SelectUserProfiles(profiles: [admin]), group: details) { now }
    }
}
