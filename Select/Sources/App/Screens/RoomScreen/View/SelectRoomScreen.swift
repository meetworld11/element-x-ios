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
    
    var body: some View {
        TimelineView(timelineContext: timelineContext)
            .background(Color.select.bgTimeline.ignoresSafeArea())
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if context.viewState.canSendMessage {
                    SelectComposerToolbar(context: composerContext, ownUserID: runtime.sessionContext?.userID ?? "")
                }
            }
            .navigationBarTitleDisplayMode(.inline)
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
            .sheet(item: reportTarget) { target in
                if let apiClient = runtime.sessionContext?.apiClient {
                    SelectReportSheet(model: SelectReportModel(target: target, apiClient: apiClient))
                }
            }
            .selectRecoveryGate(runtime.sessionContext?.sessionSecurityState) { _ in
                dismiss()
            }
    }
    
    private var reportTarget: Binding<SelectReportTarget?> {
        Binding { runtime.reportTarget } set: { runtime.reportTarget = $0 }
    }
    
    private var header: some View {
        Button {
            context.send(viewAction: .displayRoomDetails)
        } label: {
            HStack(spacing: Spacing.s8) {
                RoomAvatarImage(avatar: context.viewState.roomAvatar, avatarSize: .room(on: .timeline), mediaProvider: context.mediaProvider)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.avatar / 2, style: .continuous))
                Text(context.viewState.roomTitle)
                    .font(.select.bodyEmphasis)
                    .foregroundStyle(.select.textPrimary)
                    .lineLimit(1)
                if context.viewState.isDM {
                    SelectIconView(.lock, size: 14, accessibilityLabel: SL10n.a11ySelectEncrypted)
                        .foregroundStyle(.select.accent)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(SelectA11yIdentifiers.roomHeader)
    }
}
