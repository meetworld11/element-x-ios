//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The upstream join screen in the Select way.
///
/// - A direct chat from a stranger, or a group the bot let the user into, opens straight away (§3.2):
///   «Открываем чат…» while the invite is accepted, no «Принять / Отклонить»; the group shows «Вступаем…» in its card.
/// - A Select group shows its backend details and the user's status (Figma «Группа до вступления»): «Вступить»,
///   «Отправить запрос» with a message to the admin, the pending request, or the rejection with when asking
///   again is possible (AC-C18).
/// - Anything else keeps the upstream screen.
struct SelectJoinRoomScreen: View {
    @ObservedObject var context: JoinRoomScreenViewModel.Context
    let original: JoinRoomScreen
    let autoAction: SelectJoinRoomAutoAction
    let runtime: SelectRuntime
    /// Set from the start only in previews, otherwise by `loadGroup()`.
    @State var group: SelectGroupPreviewModel?
    
    /// The automatic action goes out once per screen; the upstream view model ignores a second join anyway.
    @State private var hasSentAction = false
    @State private var hasFailed = false
    @State private var hasLookedUpGroup = false
    /// The chat's name outlives its inviter: upstream drops the inviter as soon as the user is in.
    @State private var lastName: String?
    /// The last mode other than `.loading`.
    @State private var settledMode: JoinRoomScreenMode?
    
    var body: some View {
        Group {
            if let group, mode != .loading, !isAutomatic || !hasFailed {
                SelectGroupPreview(context: context, model: group, runtime: runtime, isJoining: isAutomatic)
            } else if mode == .loading || isAutomatic || isLookingUpGroup {
                joining
            } else {
                original
            }
        }
        .onChange(of: Self.name(in: context.viewState), initial: true) { _, name in
            lastName = name ?? lastName
        }
        .task(id: AutomaticActionID(mode: mode, isAutomatic: isAutomatic)) {
            await sendAutomaticAction()
        }
        .task(id: mode) {
            await loadGroup()
            await refreshGroup()
        }
        .task(id: isRequestWaiting) {
            if isRequestWaiting {
                await group?.waitForAnswer()
            }
        }
    }
    
    /// An invite becomes automatic once its group is found, with the mode the same.
    private struct AutomaticActionID: Equatable {
        let mode: JoinRoomScreenMode
        let isAutomatic: Bool
    }
    
    private var joining: some View {
        SelectStatusLayout(icon: .chatCircleText,
                           title: title,
                           message: message) {
            if !hasFailed {
                ProgressView()
                    .accessibilityLabel(SL10n.screenSelectJoinOpening)
            }
        } buttons: {
            if hasFailed {
                Button(SL10n.actionSelectRetry) {
                    hasFailed = false
                    context.send(viewAction: .acceptInvite)
                    Task { await waitForJoin() }
                }
                .buttonStyle(.select(fillsWidth: true))
                Button(SL10n.actionSelectDecline) {
                    context.send(viewAction: .declineInvite)
                }
                .buttonStyle(.select(.secondary, fillsWidth: true))
            }
        }
        .alert(item: $context.alertInfo)
        .navigationBarTitleDisplayMode(.inline)
    }
    
    /// `nil` until the name is known.
    private var name: String? {
        group?.name ?? Self.name(in: context.viewState) ?? lastName
    }
    
    /// Without a name upstream's title is «Предпросмотр недоступен», so here it's `nil`.
    static func name(in viewState: JoinRoomScreenViewState) -> String? {
        guard viewState.mode != .loading, let details = viewState.roomDetails else { return nil }
        let isFromInviter = viewState.mode == .invited(isDM: true) && details.inviter != nil
        return isFromInviter ? viewState.title : details.name
    }
    
    private var title: String {
        name ?? (hasFailed ? SL10n.screenSelectJoinFailed : SL10n.screenSelectJoinOpening)
    }
    
    /// Empty when the title says it all. A group that joins by itself says so in its card.
    private var message: String {
        if name == nil {
            ""
        } else if hasFailed {
            SL10n.screenSelectJoinFailed
        } else {
            group == nil ? SL10n.screenSelectJoinOpening : ""
        }
    }
    
    private var mode: JoinRoomScreenMode {
        context.viewState.mode
    }
    
    private var roomID: String {
        context.viewState.roomID
    }
    
    private var inviterID: String? {
        context.viewState.roomDetails?.inviter?.id
    }
    
    /// Every Select group is created by the bot.
    private var roomCreator: String? {
        group == nil ? nil : autoAction.botUserID
    }
    
    private var isAutomatic: Bool {
        autoAction.isAutomatic(mode, roomCreator: roomCreator, inviter: inviterID, myStatus: group?.myStatus)
    }
    
    private var isRequestWaiting: Bool {
        mode == .knocked && group != nil
    }
    
    /// A group the lists haven't met, from a push or a link, is searched in the catalogue by its name.
    private var isLookingUpGroup: Bool {
        group == nil && !hasLookedUpGroup && runtime.sessionContext != nil && groupName != nil
    }
    
    /// `nil` for a direct chat and until the room's details load.
    private var groupName: String? {
        mode == .loading || mode == .invited(isDM: true) ? nil : context.viewState.roomDetails?.name
    }
    
    private func loadGroup() async {
        guard group == nil, let session = runtime.sessionContext else { return }
        if runtime.knownGroups[roomID] == nil, let groupName {
            await SelectRoomModel(roomID: roomID, runtime: runtime).loadGroup(named: groupName)
            guard !Task.isCancelled else { return }
            hasLookedUpGroup = true
        }
        guard let summary = runtime.knownGroups[roomID] else { return }
        let model = SelectGroupPreviewModel(summary: summary, apiClient: session.apiClient, userProfiles: session.userProfiles)
        group = model
        // Not a part of this task, which a change of the mode cancels.
        Task { await model.load() }
    }
    
    /// Asks for the group again when the mode changes under the open screen: the admin declined or the server refused.
    private func refreshGroup() async {
        let mode = mode
        guard mode != .loading, !Task.isCancelled else { return }
        let previousMode = settledMode
        settledMode = mode
        if let previousMode, previousMode != mode {
            await group?.membershipDidChange(to: mode)
        }
    }
    
    private func sendAutomaticAction() async {
        // «Вступить» on the catalogue card: join once the screen can.
        if mode == .joinable, runtime.pendingJoinRoomID == roomID, group?.isBlocked != true {
            runtime.pendingJoinRoomID = nil
            context.send(viewAction: .join)
            return
        }
        guard !hasSentAction, isAutomatic else { return }
        let start = Date.now
        while !Task.isCancelled {
            if let action = autoAction.action(for: mode, roomCreator: roomCreator, inviter: inviterID, myStatus: group?.myStatus,
                                              elapsed: Date.now.timeIntervalSince(start)) {
                hasSentAction = true
                context.send(viewAction: action)
                await waitForJoin()
                return
            }
            try? await Task.sleep(for: .seconds(1))
        }
    }
    
    /// A join that hasn't left the screen after the grace period failed: the upstream toast is gone by then.
    private func waitForJoin() async {
        try? await Task.sleep(for: .seconds(SelectJoinRoomAutoAction.groupGracePeriod))
        if !Task.isCancelled, mode.isInvite {
            hasFailed = true
        }
    }
}

/// A Select group before joining (Figma «Группа до вступления» 1:3183, 2041:150, «Группа: вступаем…» 2041:199): the cover, the details, then the
/// status and the actions below the line.
private struct SelectGroupPreview: View {
    @ObservedObject var context: JoinRoomScreenViewModel.Context
    let model: SelectGroupPreviewModel
    let runtime: SelectRuntime
    /// The admin let the user in: the screen joins by itself.
    var isJoining = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s16) {
                SelectRemoteImage(url: model.cover, name: model.name, mediaProvider: runtime.sessionContext?.mediaProvider,
                                  width: nil, height: 200, cornerRadius: Radius.card)
                VStack(alignment: .leading, spacing: Spacing.s4) {
                    SelectScreenTitle(title: model.name)
                    if let cityName = runtime.cityNames[model.cityID] {
                        Text(cityName)
                            .font(.select.bodySecondary)
                            .foregroundStyle(.select.textSecondary)
                    }
                }
                .padding(.top, Spacing.s4)
                // Pinned, the status and the actions would take half the screen at accessibility sizes.
                if dynamicTypeSize.isAccessibilitySize {
                    status
                }
                if let description = model.description {
                    Text(description)
                        .font(.select.body)
                        .foregroundStyle(.select.textPrimary)
                }
                VStack(alignment: .leading, spacing: Spacing.s12) {
                    if let adminName = model.adminName {
                        HStack(spacing: Spacing.s12) {
                            // A circle: the radius is half the size.
                            SelectRemoteImage(url: model.adminAvatarURL, name: adminName, mediaProvider: runtime.sessionContext?.mediaProvider, width: 32, height: 32)
                            Text(SL10n.screenSelectGroupAdmin(adminName))
                                .font(.select.bodySecondary)
                                .foregroundStyle(.select.textPrimary)
                        }
                    }
                    Text(SL10n.screenSelectGroupMembers(model.memberCount))
                        .font(.select.bodySecondary)
                        .foregroundStyle(.select.textSecondary)
                }
                if dynamicTypeSize.isAccessibilitySize {
                    actions
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Spacing.s16)
            .padding(.bottom, Spacing.s8)
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .selectBottomBar(isPresented: !dynamicTypeSize.isAccessibilitySize, topPadding: Spacing.s16) {
            status
            actions
        }
        .alert(item: $context.alertInfo)
        .navigationBarTitleDisplayMode(.inline)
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
                banner(SL10n.screenSelectGroupRequestApproved)
            }
        } else if let rejoinText = model.rejoinText {
            banner([rejoinText, model.reason.map(SL10n.screenSelectGroupReason)].compactMap(\.self).joined(separator: "\n"))
        } else if isWaiting {
            banner(SL10n.screenSelectGroupRequestWaiting)
        }
    }
    
    @ViewBuilder
    private var actions: some View {
        if isJoining {
            Button(SL10n.screenSelectGroupJoining) { }
                .buttonStyle(.select(size: .medium, fillsWidth: true))
                .disabled(true)
        } else if model.rejoinText != nil {
            Button(model.kind == .open ? SL10n.actionSelectJoin : SL10n.actionSelectSendRequest) { }
                .buttonStyle(.select(size: .medium, fillsWidth: true))
                .disabled(true)
            if model.kind == .closed {
                messageField
                    .disabled(true)
            }
        } else if isWaiting {
            Button(SL10n.actionSelectWithdrawRequest) {
                context.send(viewAction: .cancelKnock)
            }
            .buttonStyle(.select(.secondary, size: .medium, fillsWidth: true))
        } else if model.kind == .open || context.viewState.mode.isInvite {
            Button(SL10n.actionSelectJoin) { send(.join) }
                .buttonStyle(.select(size: .medium, fillsWidth: true))
                .accessibilityIdentifier(SelectA11yIdentifiers.groupJoin)
        } else {
            Button(SL10n.actionSelectSendRequest) { send(.knock) }
                .buttonStyle(.select(size: .medium, fillsWidth: true))
                .accessibilityIdentifier(SelectA11yIdentifiers.groupRequest)
            messageField
        }
    }
    
    private var messageField: some View {
        SelectTextArea(placeholder: SL10n.screenSelectGroupRequestMessage, text: $context.knockMessage, lineLimit: 1...3)
    }
    
    /// The state of the user's request, with the clock of waiting.
    private func banner(_ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.s8) {
            SelectIconView(.clock, size: 20, relativeTo: .subheadline)
                .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + Spacing.s4 }
            Text(text)
                .font(.select.bodySecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(.select.textPrimary)
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s14)
        .background(.select.bgSecondary, in: RoundedRectangle(cornerRadius: Radius.inputCompact, style: .continuous))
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
    /// 13:30 in any time zone: asking again is possible from 14:30, as in Figma.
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
                                 autoAction: .init(userID: "@alice:select.test"),
                                 runtime: runtime)
        }
        .previewDisplayName("Direct chat")
        // The inviter's name becomes the title once the room is known to be a direct chat.
        .snapshotPreferences(expect: directChat.viewModel.context.$viewState.map { $0.mode == .invited(isDM: true) && $0.roomDetails?.inviter != nil })
        
        NavigationStack {
            SelectJoinRoomScreen(context: group.viewModel.context,
                                 original: JoinRoomScreen(context: group.viewModel.context),
                                 autoAction: .init(userID: "@alice:select.test"),
                                 runtime: runtime)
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
                                 autoAction: .init(userID: "@alice:select.test"),
                                 runtime: groupRuntime,
                                 group: model(.invited))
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
