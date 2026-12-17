//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The upstream join screen in the Select way.
///
/// - A direct chat from a stranger, or a group the bot let the user into, opens straight away (§3.2):
///   «Открываем чат…» while the invite is accepted, no «Принять / Отклонить».
/// - A Select group shows its backend details and the user's status (Figma «Группа до вступления»): «Вступить»,
///   «Отправить запрос» with a message to the admin, the pending request, or the rejection with when asking
///   again is possible (AC-C18).
/// - Anything else keeps the upstream screen.
struct SelectJoinRoomScreen: View {
    @ObservedObject var context: JoinRoomScreenViewModel.Context
    let original: JoinRoomScreen
    let autoAction: SelectJoinRoomAutoAction
    let runtime: SelectRuntime
    
    /// The automatic action goes out once per screen; the upstream view model ignores a second join anyway.
    @State private var hasSentAction = false
    @State private var hasFailed = false
    @State private var group: SelectGroupPreviewModel?
    
    var body: some View {
        Group {
            if mode == .loading || isAutomatic {
                joining
            } else if let group {
                SelectGroupPreview(context: context, model: group, runtime: runtime)
            } else {
                original
            }
        }
        .task(id: mode) {
            await sendAutomaticAction()
        }
        .task {
            await loadGroup()
        }
    }
    
    private var joining: some View {
        SelectStatusLayout(icon: .chatCircleText,
                           title: group?.name ?? context.viewState.title,
                           message: hasFailed ? SL10n.screenSelectJoinFailed : (group == nil ? SL10n.screenSelectJoinOpening : SL10n.screenSelectGroupJoining)) {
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
    
    private func loadGroup() async {
        guard let summary = runtime.knownGroups[roomID], let apiClient = runtime.sessionContext?.apiClient else { return }
        let model = SelectGroupPreviewModel(summary: summary, apiClient: apiClient)
        group = model
        await model.load()
    }
    
    private func sendAutomaticAction() async {
        if mode == .forbidden {
            await group?.load()
        }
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

/// A Select group before joining (Figma «Группа до вступления» 1:3183, 2041:150): the cover, the details, then the
/// status and the actions below the line.
private struct SelectGroupPreview: View {
    @ObservedObject var context: JoinRoomScreenViewModel.Context
    let model: SelectGroupPreviewModel
    let runtime: SelectRuntime
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s16) {
                SelectRemoteImage(url: model.cover, name: model.name, mediaProvider: runtime.sessionContext?.mediaProvider,
                                  width: nil, height: 200, cornerRadius: Radius.card)
                VStack(alignment: .leading, spacing: Spacing.s4) {
                    SelectScreenTitle(title: model.name)
                    Text([runtime.cityNames[model.cityID], model.kind == .open ? SL10n.screenSelectGroupKindOpen : SL10n.screenSelectGroupKindClosedTitle]
                        .compactMap(\.self).joined(separator: " · "))
                        .font(.select.bodySecondary)
                        .foregroundStyle(.select.textSecondary)
                }
                // Pinned, the status and the actions would take half the screen at accessibility sizes.
                if dynamicTypeSize.isAccessibilitySize {
                    status
                }
                if let description = model.description {
                    Text(description)
                        .font(.select.body)
                        .foregroundStyle(.select.textPrimary)
                }
                if let adminNick = model.adminNick {
                    HStack(spacing: Spacing.s12) {
                        SelectAvatar(name: adminNick, size: .reply)
                        Text(SL10n.screenSelectGroupAdmin("@\(adminNick)"))
                            .font(.select.bodySecondary)
                            .foregroundStyle(.select.textPrimary)
                    }
                }
                Text(SL10n.screenSelectGroupMembers(model.memberCount))
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textSecondary)
                if dynamicTypeSize.isAccessibilitySize {
                    actions
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s8)
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .selectBottomBar(isPresented: !dynamicTypeSize.isAccessibilitySize) {
            status
            actions
        }
        .alert(item: $context.alertInfo)
        .navigationBarTitleDisplayMode(.inline)
    }
    
    private var isWaiting: Bool {
        context.viewState.mode == .knocked || model.myStatus == .knocked
    }
    
    @ViewBuilder
    private var status: some View {
        if let rejoinText = model.rejoinText {
            banner([SL10n.screenSelectGroupRequestRejected, model.reason.map(SL10n.screenSelectGroupReason), rejoinText].compactMap(\.self).joined(separator: "\n"))
        } else if isWaiting {
            banner(SL10n.screenSelectGroupRequestWaiting)
        }
    }
    
    @ViewBuilder
    private var actions: some View {
        if model.rejoinText != nil {
            Button(model.kind == .open ? SL10n.actionSelectJoin : SL10n.actionSelectSendRequest) { }
                .buttonStyle(.select(fillsWidth: true))
                .disabled(true)
        } else if isWaiting {
            Button(SL10n.actionSelectWithdrawRequest) {
                context.send(viewAction: .cancelKnock)
            }
            .buttonStyle(.select(.secondary, fillsWidth: true))
        } else if model.kind == .open {
            Button(SL10n.actionSelectJoin) { send(.join) }
                .buttonStyle(.select(fillsWidth: true))
                .accessibilityIdentifier(SelectA11yIdentifiers.groupJoin)
        } else {
            Button(SL10n.actionSelectSendRequest) { send(.knock) }
                .buttonStyle(.select(fillsWidth: true))
                .accessibilityIdentifier(SelectA11yIdentifiers.groupRequest)
            SelectTextArea(placeholder: SL10n.screenSelectGroupRequestMessage, text: $context.knockMessage, lineLimit: 1...3)
        }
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
        .padding(.vertical, Spacing.s12)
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
    static let runtime = SelectRuntime()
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
        // The inviter, whose name is the title, comes after the room's details.
        .snapshotPreferences(expect: directChat.viewModel.context.$viewState.map { $0.roomDetails?.inviter != nil })
        
        NavigationStack {
            SelectJoinRoomScreen(context: group.viewModel.context,
                                 original: JoinRoomScreen(context: group.viewModel.context),
                                 autoAction: .init(userID: "@alice:select.test"),
                                 runtime: runtime)
        }
        .previewDisplayName("Not a Select group")
        .snapshotPreferences(expect: group.viewModel.context.$viewState.map { $0.roomDetails != nil })
        
        preview(.none)
            .previewDisplayName("Group")
        preview(.knocked)
            .previewDisplayName("Group requested")
        preview(.rejected)
            .previewDisplayName("Group rejected")
        preview(.rejected, reason: "Нет заполненного профиля")
            .previewDisplayName("Group rejected with reason")
    }
    
    static func preview(_ status: SelectMyGroupStatus, reason: String? = nil) -> some View {
        let summary = SelectGroupSummary(groupID: "closed", roomID: "!closed:select.test", kind: .closed, name: "Ужины в центре", cityID: "moscow",
                                         description: "Ужины и встречи в центре Москвы. Ищем ресторан на вечер, бронируем вместе и делимся находками.",
                                         cover: .mockMXCAvatar, memberCount: 128, myStatus: status)
        let details = SelectGroup(groupID: summary.groupID, roomID: summary.roomID, kind: .closed, name: summary.name, cityID: summary.cityID,
                                  description: summary.description, cover: summary.cover, memberCount: summary.memberCount, myStatus: status,
                                  reason: reason,
                                  rejoinAllowedAt: status == .rejected ? now.addingTimeInterval(3600) : nil)
        let model = SelectGroupPreviewModel(summary: summary, apiClient: SelectAPIClientMock(.existingUser), group: details, adminNick: "ekaterina_sokolova") { now }
        return NavigationStack {
            SelectGroupPreview(context: group.viewModel.context, model: model, runtime: groupRuntime)
        }
    }
}
