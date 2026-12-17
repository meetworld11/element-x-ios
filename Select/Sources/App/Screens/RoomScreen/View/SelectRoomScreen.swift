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
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var newMessages = SelectNewMessagesCounter()
    
    var body: some View {
        TimelineView(timelineContext: timelineContext)
            .environment(\.selectTimelineBackground, true)
            .overlay(alignment: .bottomTrailing) {
                if timelineContext.viewState.shouldShowScrollToBottomButton {
                    SelectScrollToBottomButton(newMessagesCount: newMessages.count) {
                        timelineContext.send(viewAction: .scrollToBottom)
                    }
                    .padding(.trailing, Spacing.s16)
                    .padding(.bottom, Spacing.s4)
                }
            }
            .background(Color.select.bgTimeline.ignoresSafeArea())
            .safeAreaInset(edge: .top, spacing: 0) {
                VStack(spacing: 0) {
                    if let details = context.viewState.footerDetails {
                        identityWarning(SelectIdentityWarning(details))
                    }
                    if context.viewState.hasOngoingCall {
                        ongoingCall
                    }
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if context.viewState.canSendMessage {
                    // The reply header inside the composer is upstream's and reads the timeline context.
                    SelectComposerToolbar(context: composerContext, ownUserID: runtime.sessionContext?.userID ?? "")
                        .environmentObject(timelineContext)
                        .environment(\.timelineContext, timelineContext)
                        .environment(\.shouldAutomaticallyLoadImages, !timelineContext.viewState.hideTimelineMedia)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.select.bgScreen, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    header
                }
                if context.viewState.shouldShowCallButton {
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            context.send(viewAction: .displayCall(isVoiceCall: false))
                        } label: {
                            SelectIconView(.videoCamera, size: 24)
                                .foregroundStyle(.select.accent)
                        }
                        .accessibilityLabel(SL10n.a11yVideoCall)
                        .accessibilityIdentifier(SelectA11yIdentifiers.roomCall)
                    }
                }
            }
            .alert(item: $context.alertInfo)
            .timelineMediaPreview(viewModel: $context.mediaPreviewViewModel)
            .onChange(of: timelineContext.viewState.timelineState.itemViewStates.last?.id, initial: true) { updateNewMessages() }
            .onChange(of: timelineContext.viewState.isAtBottomAndLive) { updateNewMessages() }
            .sheet(item: reportTarget) { target in
                if let apiClient = runtime.sessionContext?.apiClient {
                    SelectReportSheet(model: SelectReportModel(target: target, apiClient: apiClient))
                }
            }
            .selectRecoveryGate(runtime.sessionContext?.sessionSecurityState) { _ in
                dismiss()
            }
    }
    
    /// Someone's encryption keys changed. The banner's colour is translucent, and messages scroll under it.
    private func identityWarning(_ warning: SelectIdentityWarning) -> some View {
        SelectWarningBanner(text: warning.text, action: .init(title: warning.actionTitle) {
            context.send(viewAction: .footerViewAction(warning.action))
        })
        .background(Color.select.bgScreen)
    }
    
    /// The call in progress (Figma «Группа: идёт звонок»): joining it opens Element Call.
    private var ongoingCall: some View {
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s12)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
        return layout {
            Text(SL10n.screenSelectRoomOngoingCallTitle)
                .font(.select.bodySecondary)
                .foregroundStyle(.select.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            if context.viewState.canJoinCall {
                Button(SL10n.actionSelectJoinCall) {
                    context.send(viewAction: .displayCall(isVoiceCall: false))
                }
                .buttonStyle(.select(size: .capsule))
                .accessibilityIdentifier(SelectA11yIdentifiers.roomJoinCall)
            }
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s12)
        .selectCard()
        .selectShadow(SelectShadow.small)
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s8)
    }
    
    private var reportTarget: Binding<SelectReportTarget?> {
        Binding { runtime.reportTarget } set: { runtime.reportTarget = $0 }
    }
    
    private var header: some View {
        Button {
            context.send(viewAction: .displayRoomDetails)
        } label: {
            HStack(spacing: Spacing.s8) {
                SelectRemoteImage(url: context.viewState.roomAvatar.selectURL, name: context.viewState.roomTitle, mediaProvider: context.mediaProvider,
                                  width: 40, height: 40, cornerRadius: Radius.avatarSmall)
                VStack(alignment: .leading, spacing: 0) {
                    Text(context.viewState.roomTitle)
                        .font(.select.bodyEmphasis)
                        .foregroundStyle(.select.textPrimary)
                        .lineLimit(1)
                    if context.viewState.hasOngoingCall {
                        Label(SL10n.screenSelectRoomOngoingCall, systemImage: "circle.fill")
                            .labelStyle(OngoingCallLabelStyle())
                            .font(.select.caption)
                            .foregroundStyle(.select.accent)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }
                if context.viewState.isDM {
                    SelectIconView(.lock, size: 14, accessibilityLabel: SL10n.a11ySelectEncrypted)
                        .foregroundStyle(.select.accent)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(SelectA11yIdentifiers.roomHeader)
    }
    
    private func updateNewMessages() {
        newMessages.update(with: timelineContext.viewState.timelineState, isAtBottom: timelineContext.viewState.isAtBottomAndLive)
    }
}

/// A small dot before the call text.
private struct OngoingCallLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Spacing.s4) {
            configuration.icon
                .imageScale(.small)
                .scaleEffect(0.5)
                .accessibilityHidden(true)
            configuration.title
        }
    }
}
