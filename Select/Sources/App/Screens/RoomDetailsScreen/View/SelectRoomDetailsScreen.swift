//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The details of a direct chat in the Select style: the other person's avatar and name, call and mute, then media,
/// and report and block in a card of their own.
///
/// No leaving, renaming or changing the avatar: a Select direct chat stays as it is (the server refuses those
/// too). Groups keep the upstream screen until their own one (P4.4).
struct SelectRoomDetailsScreen: View {
    @Bindable var context: RoomDetailsScreenViewModel.Context
    let runtime: SelectRuntime
    @State private var isConfirmingBlock = false
    @State private var reportTarget: SelectReportTarget?
    
    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.s24) {
                header
                actions
                media
                if let recipient {
                    dangerRows(recipient)
                }
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.top, Spacing.s8)
            .padding(.bottom, Spacing.s16)
        }
        .background(Color.select.bgGrouped)
        .navigationBarTitleDisplayMode(.inline)
        .alert(item: $context.alertInfo)
        .alert(item: $context.ignoreUserRoomAlertItem) { item in
            Button(item.cancelTitle, role: .cancel) { }
            Button(item.confirmationTitle, role: .destructive) {
                context.send(viewAction: item.viewAction)
            }
        } message: { item in
            Text(item.description)
        }
        .selectBlockConfirmation(name: name, isPresented: $isConfirmingBlock) { context.send(viewAction: .ignoreConfirmed) }
        .selectSheet(item: $reportTarget, background: .select.bgGrouped) { target in
            if let apiClient = runtime.sessionContext?.apiClient {
                SelectReportSheet(model: SelectReportModel(target: target, apiClient: apiClient))
            }
        }
        .interactiveQuickLook(item: $context.mediaPreviewItem, allowEditing: false)
    }
    
    private var recipient: RoomMemberDetails? {
        context.viewState.dmRecipientInfo?.member
    }
    
    private var name: String {
        recipient?.name ?? recipient?.id ?? context.viewState.details.name ?? ""
    }
    
    private var header: some View {
        SelectPersonHeader(avatarURL: recipient?.avatarURL, name: name, mediaProvider: context.mediaProvider) {
            if context.viewState.isEncrypted {
                HStack(spacing: Spacing.s4) {
                    SelectIconView(.lock, size: 16, relativeTo: .subheadline)
                    Text(SL10n.a11ySelectEncrypted)
                }
                .foregroundStyle(.select.textSecondary)
            }
        }
    }
    
    private var actions: some View {
        SelectButtonRow {
            if context.viewState.canJoinCall {
                SelectActionTile(title: SL10n.actionSelectCall, icon: .videoCamera, kind: .prominent) {
                    context.send(viewAction: .processTapCall(isVoiceCall: false))
                }
            }
            SelectActionTile(title: context.viewState.areNotificationsMuted ? SL10n.actionSelectUnmute : SL10n.actionSelectMute,
                             icon: context.viewState.areNotificationsMuted ? .bell : .bellSlash) {
                context.send(viewAction: .processToggleMuteNotifications)
            }
            .disabled(context.viewState.isProcessingMuteToggleAction)
        }
    }
    
    private var media: some View {
        SelectListRow(title: SL10n.screenSelectDmDetailsMedia, icon: .photo, tint: .blue, accessory: .chevron) {
            context.send(viewAction: .processTapMediaEvents)
        }
        .selectCard()
    }
    
    private func dangerRows(_ recipient: RoomMemberDetails) -> some View {
        VStack(spacing: 0) {
            // To the Select moderators, not to the homeserver as upstream.
            SelectListRow(title: SL10n.actionSelectReport, style: .danger) {
                reportTarget = SelectReportTarget(targetUserID: recipient.id, name: name)
            }
            Group {
                if recipient.isIgnored {
                    SelectListRow(title: SL10n.actionSelectUnblock, style: .accent) { context.send(viewAction: .processTapUnignore) }
                } else {
                    SelectListRow(title: SL10n.actionSelectBlock, style: .danger) { isConfirmingBlock = true }
                }
            }
            .disabled(context.viewState.isProcessingIgnoreRequest)
        }
        .selectCard()
    }
}

// MARK: - Previews

struct SelectRoomDetailsScreen_Previews: PreviewProvider, TestablePreview {
    static let viewModel = makeViewModel()
    
    static var previews: some View {
        NavigationStack {
            SelectRoomDetailsScreen(context: viewModel.context, runtime: SelectRuntime())
        }
        .snapshotPreferences(expect: viewModel.context.observe(\.viewState.dmRecipientInfo).map { $0 != nil })
    }
    
    static func makeViewModel() -> RoomDetailsScreenViewModel {
        let anna = RoomMemberProxyMock(with: .init(userID: "@anna:select.test", displayName: "Анна Смирнова", membership: .join))
        let roomProxy = JoinedRoomProxyMock(.init(id: "dm", name: "Анна Смирнова", isDirect: true, isEncrypted: true,
                                                  members: [.mockMe, anna], heroes: [anna]))
        let clientProxy = ClientProxyMock(.init())
        clientProxy.userIdentityForFallBackToServerClosure = { _, _ in .success(UserIdentityProxyMock(.init())) }
        return RoomDetailsScreenViewModel(roomProxy: roomProxy,
                                          userSession: UserSessionMock(.init(clientProxy: clientProxy)),
                                          analyticsService: AnalyticsServiceMock(.init()),
                                          userIndicatorController: UserIndicatorControllerMock(),
                                          notificationSettingsProxy: NotificationSettingsProxyMock(with: .init()),
                                          attributedStringBuilder: AttributedStringBuilder(mentionBuilder: MentionBuilder()))
    }
}
