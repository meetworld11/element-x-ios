//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Replaces the upstream `RoomScreen` (Figma «Группа (чат)» 1:560, «Личный чат» 1:689): the Select header,
/// the timeline drawn by `SelectTimelineItemViewHook` and the Select composer, behind the recovery key gate.
///
/// A push or a deep link can open a room without the home screen, so the gate is here too; its choices go
/// back to the home screen's gate (R28).
struct SelectRoomScreen: View {
    @ObservedObject var context: RoomScreenViewModelType.Context
    @ObservedObject var timelineContext: TimelineViewModelType.Context
    let composerContext: ComposerToolbarViewModel.Context
    let runtime: SelectRuntime
    @Environment(\.dismiss) private var dismiss
    @State private var model: SelectRoomModel
    @State private var newMessages = SelectNewMessagesCounter()
    @State private var isAttaching: Bool
    
    /// `blockedUsers` is `nil` without a session. Previews set `model` and `isAttaching`.
    init(context: RoomScreenViewModelType.Context,
         timelineContext: TimelineViewModelType.Context,
         composerContext: ComposerToolbarViewModel.Context,
         runtime: SelectRuntime,
         blockedUsers: SelectBlockedUsersProtocol? = nil,
         model: SelectRoomModel? = nil,
         isAttaching: Bool = false) {
        self.context = context
        self.timelineContext = timelineContext
        self.composerContext = composerContext
        self.runtime = runtime
        _model = State(initialValue: model ?? SelectRoomModel(roomID: timelineContext.viewState.roomID, runtime: runtime, blockedUsers: blockedUsers))
        _isAttaching = State(initialValue: isAttaching)
    }
    
    var body: some View {
        TimelineView(timelineContext: timelineContext)
            .environment(\.selectTimelineBackground, true)
            .overlay(alignment: .top) { timelineFade(height: Spacing.s32, from: .top) }
            .overlay(alignment: .bottom) { timelineFade(height: Spacing.s12, from: .bottom) }
            .overlay { timelineOverlay }
            .overlay(alignment: .bottomTrailing) {
                if timelineContext.viewState.shouldShowScrollToBottomButton, !isAttaching {
                    SelectScrollToBottomButton(newMessagesCount: newMessages.count) {
                        timelineContext.send(viewAction: .scrollToBottom)
                    }
                    .padding(.trailing, Spacing.s16)
                    .padding(.bottom, Spacing.s8)
                }
            }
            .background(Color.select.bgTimeline)
            .safeAreaInset(edge: .top, spacing: 0) { banners }
            .safeAreaInset(edge: .bottom, spacing: 0) { composer.selectKeepsKeyboard() }
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
            .fixesTitleViewOnCancelledPop()
            .toolbar { toolbar }
            .alert(item: $context.alertInfo)
            .timelineMediaPreview(viewModel: $context.mediaPreviewViewModel)
            .onChange(of: timelineContext.viewState.timelineState.itemViewStates.last?.id, initial: true) { updateNewMessages() }
            .onChange(of: timelineContext.viewState.isAtBottomAndLive) { updateNewMessages() }
            .task { await model.observeRoom() }
            .task { await model.observeBlockedUsers() }
            .task(id: context.viewState.isDM) {
                if !context.viewState.isDM {
                    await model.loadGroup(named: context.viewState.roomTitle)
                }
            }
            .selectSheet(item: reportTarget, background: .select.bgGrouped) { target in
                if let apiClient = runtime.sessionContext?.apiClient {
                    SelectReportSheet(model: SelectReportModel(target: target, apiClient: apiClient))
                }
            }
            .selectRecoveryGate(runtime.sessionContext?.sessionSecurityState) { _ in
                dismiss()
            }
    }
    
    // MARK: Timeline
    
    /// The messages dissolve at the edges of the timeline: the upstream table is cut there and doesn't go under the bars.
    private func timelineFade(height: CGFloat, from edge: UnitPoint) -> some View {
        LinearGradient(colors: [.select.bgTimeline, .select.bgTimeline.opacity(0)], startPoint: edge, endPoint: edge == .top ? .bottom : .top)
            .frame(height: height)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
    
    @ViewBuilder
    private var timelineOverlay: some View {
        if isAttaching {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture { isAttaching = false }
                .accessibilityHidden(true)
        } else if timelineContext.viewState.isSelectChatEmpty, restriction == nil {
            SelectEmptyState(icon: .chatCircleText, title: SL10n.screenSelectRoomFirstMessage, message: SL10n.screenSelectTimelineEncryptionNotice)
                .allowsHitTesting(false)
        }
    }
    
    // MARK: Banners
    
    private var banners: some View {
        VStack(spacing: 0) {
            if let details = context.viewState.footerDetails {
                identityWarning(SelectIdentityWarning(details))
            }
            if context.viewState.shouldSeeKnockRequests {
                SelectKnockRequestsBanner(count: context.viewState.displayedKnockRequests.count) {
                    context.send(viewAction: .viewKnockRequests)
                }
            }
            if context.viewState.hasOngoingCall {
                SelectOngoingCallBanner(participantCount: model.callParticipantCount, onJoin: joinCall)
            }
        }
    }
    
    /// Someone's encryption keys changed.
    private func identityWarning(_ warning: SelectIdentityWarning) -> some View {
        SelectRoomBanner(icon: .warning, iconColor: .select.badgeAdminText, text: warning.text, action: .init(title: warning.actionTitle) {
            context.send(viewAction: .footerViewAction(warning.action))
        })
    }
    
    private var partnerID: String? {
        timelineContext.viewState.selectPartnerID
    }
    
    private var isPartnerBlocked: Bool {
        partnerID.map(model.blockedUserIDs.contains) ?? false
    }
    
    private func unblock(_ userID: String) {
        Task {
            if await !model.unblock(userID) {
                context.alertInfo = .init(id: .unknown, title: L10n.commonError)
            }
        }
    }
    
    private var joinCall: (() -> Void)? {
        guard context.viewState.canJoinCall, !context.viewState.isParticipatingInOngoingCall else { return nil }
        return { startCall() }
    }
    
    // MARK: Composer
    
    @ViewBuilder
    private var composer: some View {
        if restriction == .blocked, let partnerID {
            SelectComposerNotice(text: SL10n.screenSelectRoomCantWriteBlocked, actionTitle: SL10n.actionSelectUnblock) { unblock(partnerID) }
                .disabled(model.isUnblocking)
        } else if let restriction {
            SelectComposerNotice(text: restriction.text)
        } else {
            SelectComposerToolbar(context: composerContext,
                                  timelineContext: timelineContext,
                                  isAttaching: $isAttaching,
                                  ownUserID: timelineContext.viewState.ownUserID,
                                  role: role)
                // The mentions in the text field read it.
                .environment(\.timelineContext, timelineContext)
        }
    }
    
    private var restriction: SelectComposerRestriction? {
        SelectComposerRestriction(canSendMessage: context.viewState.canSendMessage, isDM: context.viewState.isDM, isPartnerBlocked: isPartnerBlocked)
    }
    
    private func role(of userID: String) -> SelectRoleBadge.Role? {
        guard !context.viewState.isDM else { return nil }
        return SelectWritePrivately.role(powerLevel: runtime.roomPowerLevels[timelineContext.viewState.roomID]?[userID],
                                         platformRole: runtime.senderRoles.roles[userID])
    }
    
    // MARK: Header
    
    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .principal) {
            headerButton
        }
        if context.viewState.shouldShowCallButton, restriction != .directChat {
            ToolbarItem(placement: .primaryAction) {
                Button(action: startCall) {
                    SelectIconView(.videoCamera, size: 24)
                        .foregroundStyle(.select.accent)
                }
                .accessibilityLabel(SL10n.a11yVideoCall)
                .accessibilityIdentifier(SelectA11yIdentifiers.roomCall)
            }
        }
    }
    
    private var headerButton: some View {
        Button {
            context.send(viewAction: .displayRoomDetails)
        } label: {
            SelectRoomHeader(title: context.viewState.roomTitle,
                             avatarURL: context.viewState.roomAvatar.selectURL,
                             mediaProvider: context.mediaProvider,
                             subtitle: context.viewState.isDM ? nil : model.groupSubtitle(hasBot: hasBot),
                             hasOngoingCall: context.viewState.hasOngoingCall,
                             isDirect: context.viewState.isDM)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(SelectA11yIdentifiers.roomHeader)
    }
    
    private var hasBot: Bool {
        timelineContext.viewState.members[SelectBot.userID(onServerOf: timelineContext.viewState.ownUserID)] != nil
    }
    
    // MARK: Actions
    
    private var reportTarget: Binding<SelectReportTarget?> {
        Binding { runtime.reportTarget } set: { runtime.reportTarget = $0 }
    }
    
    private func startCall() {
        context.send(viewAction: .displayCall(isVoiceCall: false))
    }
    
    private func updateNewMessages() {
        newMessages.update(with: timelineContext.viewState.timelineState, isAtBottom: timelineContext.viewState.isAtBottomAndLive)
    }
}
