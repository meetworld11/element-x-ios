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
    
    /// `blockedUsers` is `nil` without a session. `model` and `isAttaching` are for previews.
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
            .overlay { timelineOverlay }
            .overlay(alignment: .bottomTrailing) {
                if timelineContext.viewState.shouldShowScrollToBottomButton, !isAttaching {
                    SelectScrollToBottomButton(newMessagesCount: newMessages.count) {
                        timelineContext.send(viewAction: .scrollToBottom)
                    }
                    .padding(.trailing, Spacing.s16)
                    .padding(.bottom, Spacing.s4)
                }
            }
            .background(Color.select.bgTimeline.ignoresSafeArea())
            .safeAreaInset(edge: .top, spacing: 0) { banners }
            .safeAreaInset(edge: .bottom, spacing: 0) { composer.selectKeepsKeyboard() }
            .overlay(alignment: .top) { SelectDivider() }
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.select.bgCard, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarRole(RoomHeaderView.toolbarRole)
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
            .selectSheet(item: reportTarget) { target in
                if let apiClient = runtime.sessionContext?.apiClient {
                    SelectReportSheet(model: SelectReportModel(target: target, apiClient: apiClient))
                }
            }
            .selectRecoveryGate(runtime.sessionContext?.sessionSecurityState) { _ in
                dismiss()
            }
    }
    
    // MARK: Timeline
    
    @ViewBuilder
    private var timelineOverlay: some View {
        if isAttaching {
            Color.select.bgTimeline.opacity(0.6)
                .onTapGesture { isAttaching = false }
                .accessibilityHidden(true)
        } else if timelineContext.viewState.isSelectChatEmpty, restriction == nil {
            Text(SL10n.screenSelectRoomFirstMessage)
                .font(.select.body)
                .foregroundStyle(.select.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Spacing.s16)
                .allowsHitTesting(false)
        }
    }
    
    // MARK: Banners
    
    private var banners: some View {
        VStack(spacing: 0) {
            if let partnerID, isPartnerBlocked {
                SelectBlockedBanner { unblock(partnerID) }
                    .disabled(model.isUnblocking)
                    .background(Color.select.bgTimeline)
            }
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
    
    /// Someone's encryption keys changed. The banner's colour is translucent, and messages scroll under it.
    private func identityWarning(_ warning: SelectIdentityWarning) -> some View {
        SelectWarningBanner(text: warning.text, action: .init(title: warning.actionTitle) {
            context.send(viewAction: .footerViewAction(warning.action))
        })
        .background(Color.select.bgTimeline)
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
        if let restriction {
            SelectComposerNotice(title: restriction.title, text: restriction.text)
        } else {
            SelectComposerToolbar(context: composerContext,
                                  timelineContext: timelineContext,
                                  isAttaching: $isAttaching,
                                  ownUserID: timelineContext.viewState.ownUserID,
                                  isOpenGroup: !context.viewState.isDM && model.group?.kind == .open,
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
            header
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
    
    /// At the leading edge, as in `RoomHeaderView`: the toolbar role does it from iOS 26, before it the title fills the bar.
    @ViewBuilder
    private var header: some View {
        if #available(iOS 26.0, *) {
            headerButton
        } else {
            headerButton
                .frame(idealWidth: .greatestFiniteMagnitude, maxWidth: .infinity, alignment: .leading)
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
