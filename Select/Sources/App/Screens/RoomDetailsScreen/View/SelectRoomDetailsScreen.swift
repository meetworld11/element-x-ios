//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The details of a direct chat in the Select style (Figma «Профиль пользователя», 1:824): the other person's
/// avatar and name, call, mute and block, then media and report.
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
                list
            }
            .padding(.horizontal, Spacing.s20)
            .padding(.top, Spacing.s8)
            .padding(.bottom, Spacing.s16)
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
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
        .selectSheet(isPresented: $isConfirmingBlock) {
            SelectBlockProfileSheet(name: name) {
                isConfirmingBlock = false
                context.send(viewAction: .ignoreConfirmed)
            } onCancel: {
                isConfirmingBlock = false
            }
        }
        .selectSheet(item: $reportTarget) { target in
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
            if let recipient {
                if recipient.isIgnored {
                    SelectActionTile(title: SL10n.actionSelectUnblock, icon: .lockSimpleOpen, kind: .accent) {
                        context.send(viewAction: .processTapUnignore)
                    }
                } else {
                    SelectActionTile(title: SL10n.actionSelectBlock, icon: .prohibit, kind: .danger) { isConfirmingBlock = true }
                }
            }
        }
        .disabled(context.viewState.isProcessingIgnoreRequest)
    }
    
    private var list: some View {
        VStack(spacing: 0) {
            SelectListRow(title: SL10n.screenSelectDmDetailsMedia, icon: .photo, accessory: .chevron) {
                context.send(viewAction: .processTapMediaEvents)
            }
            // To the Select moderators, not to the homeserver as upstream.
            if let recipient {
                SelectListRow(title: SL10n.actionSelectReport, icon: .flag, style: .danger) {
                    reportTarget = SelectReportTarget(targetUserID: recipient.id, name: name)
                }
            }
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
