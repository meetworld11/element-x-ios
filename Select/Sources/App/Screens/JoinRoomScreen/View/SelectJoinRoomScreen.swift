//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The upstream join screen, except that a direct chat from a stranger opens straight away (§3.2): no
/// «Принять / Отклонить», a short «Открываем чат…» while the invite is accepted.
///
/// The group's creator and the user's request status come with the groups (P4.3); until then only direct
/// chats join by themselves.
struct SelectJoinRoomScreen: View {
    @ObservedObject var context: JoinRoomScreenViewModel.Context
    let original: JoinRoomScreen
    let autoAction: SelectJoinRoomAutoAction
    
    /// The automatic action goes out once per screen; the upstream view model ignores a second join anyway.
    @State private var hasSentAction = false
    @State private var hasFailed = false
    
    var body: some View {
        Group {
            if mode == .loading || isAutomatic {
                joining
            } else {
                original
            }
        }
        .task(id: mode) {
            await sendAutomaticAction()
        }
    }
    
    private var joining: some View {
        SelectStatusLayout(icon: .chatCircleText,
                           title: context.viewState.title,
                           message: hasFailed ? SL10n.screenSelectJoinFailed : SL10n.screenSelectJoinOpening) {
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
    
    private var inviterID: String? {
        context.viewState.roomDetails?.inviter?.id
    }
    
    private var isAutomatic: Bool {
        autoAction.isAutomatic(mode, roomCreator: nil, inviter: inviterID, myStatus: nil)
    }
    
    private func sendAutomaticAction() async {
        guard !hasSentAction, isAutomatic else { return }
        let start = Date.now
        while !Task.isCancelled {
            if let action = autoAction.action(for: mode, roomCreator: nil, inviter: inviterID, myStatus: nil,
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

// MARK: - Previews

struct SelectJoinRoomScreen_Previews: PreviewProvider, TestablePreview {
    static let directChat = JoinRoomScreenPreviewWrapper(mode: .invited(isDM: true))
    static let group = JoinRoomScreenPreviewWrapper(mode: .joinable)
    
    static var previews: some View {
        NavigationStack {
            SelectJoinRoomScreen(context: directChat.viewModel.context,
                                 original: JoinRoomScreen(context: directChat.viewModel.context),
                                 autoAction: .init(userID: "@alice:select.test"))
        }
        .previewDisplayName("Direct chat")
        .snapshotPreferences(expect: directChat.viewModel.context.$viewState.map { $0.roomDetails != nil })
        
        NavigationStack {
            SelectJoinRoomScreen(context: group.viewModel.context,
                                 original: JoinRoomScreen(context: group.viewModel.context),
                                 autoAction: .init(userID: "@alice:select.test"))
        }
        .previewDisplayName("Group")
        .snapshotPreferences(expect: group.viewModel.context.$viewState.map { $0.roomDetails != nil })
    }
}
