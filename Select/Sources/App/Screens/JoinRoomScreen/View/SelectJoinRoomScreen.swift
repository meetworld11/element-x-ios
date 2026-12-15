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
                SelectGroupPreview(context: context, model: group)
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

/// A Select group before joining (Figma «Группа до вступления»).
private struct SelectGroupPreview: View {
    @ObservedObject var context: JoinRoomScreenViewModel.Context
    let model: SelectGroupPreviewModel
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s12) {
                SelectAvatar(name: model.name, size: .profile)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, Spacing.s8)
                Text(model.name)
                    .font(.select.titleLarge)
                    .foregroundStyle(.select.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(model.kind == .open ? SL10n.screenSelectGroupKindOpenFull : SL10n.screenSelectGroupKindClosedFull)
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textSecondary)
                if let description = model.description {
                    Text(description)
                        .font(.select.body)
                        .foregroundStyle(.select.textPrimary)
                }
                Text(SL10n.screenSelectGroupMembers(model.memberCount))
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s16)
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            actions
                .padding(Spacing.s16)
                .background(Color.select.bgScreen)
        }
        .alert(item: $context.alertInfo)
        .navigationBarTitleDisplayMode(.inline)
    }
    
    private var actions: some View {
        VStack(spacing: Spacing.s8) {
            if let rejoinText = model.rejoinText {
                banner(icon: .warningCircle, text: [SL10n.screenSelectGroupRequestRejected, model.reason.map(SL10n.screenSelectGroupReason), rejoinText]
                    .compactMap(\.self).joined(separator: "\n"))
                Button(model.kind == .open ? SL10n.actionSelectJoin : SL10n.actionSelectSendRequest) { }
                    .buttonStyle(.select(fillsWidth: true))
                    .disabled(true)
            } else if context.viewState.mode == .knocked || model.myStatus == .knocked {
                banner(icon: .question, text: SL10n.screenSelectGroupRequestWaiting)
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
                TextField(SL10n.screenSelectGroupRequestMessage, text: $context.knockMessage, axis: .vertical)
                    .lineLimit(1...3)
                    .padding(Spacing.s12)
                    .background(.select.bgInput, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            }
        }
    }
    
    private func banner(icon: SelectIcon, text: String) -> some View {
        HStack(alignment: .top, spacing: Spacing.s8) {
            SelectIconView(icon, size: 20)
            Text(text)
                .font(.select.bodySecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(.select.textPrimary)
        .padding(Spacing.s12)
        .background(.select.bgSecondary, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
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
    
    static var previews: some View {
        NavigationStack {
            SelectJoinRoomScreen(context: directChat.viewModel.context,
                                 original: JoinRoomScreen(context: directChat.viewModel.context),
                                 autoAction: .init(userID: "@alice:select.test"),
                                 runtime: runtime)
        }
        .previewDisplayName("Direct chat")
        .snapshotPreferences(expect: directChat.viewModel.context.$viewState.map { $0.roomDetails != nil })
        
        NavigationStack {
            SelectJoinRoomScreen(context: group.viewModel.context,
                                 original: JoinRoomScreen(context: group.viewModel.context),
                                 autoAction: .init(userID: "@alice:select.test"),
                                 runtime: runtime)
        }
        .previewDisplayName("Not a Select group")
        .snapshotPreferences(expect: group.viewModel.context.$viewState.map { $0.roomDetails != nil })
    }
}
