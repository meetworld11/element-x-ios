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
    
    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.s24) {
                header
                actions
                list
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s24)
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
        .interactiveQuickLook(item: $context.mediaPreviewItem, allowEditing: false)
    }
    
    private var recipient: RoomMemberDetails? {
        context.viewState.dmRecipientInfo?.member
    }
    
    private var name: String {
        recipient?.name ?? recipient?.id ?? context.viewState.details.name ?? ""
    }
    
    private var header: some View {
        VStack(spacing: Spacing.s8) {
            LoadableAvatarImage(url: recipient?.avatarURL,
                                name: name,
                                contentID: recipient?.id ?? context.viewState.details.id,
                                avatarSize: .user(on: .memberDetails),
                                mediaProvider: context.mediaProvider)
                .accessibilityHidden(true)
                .padding(.bottom, Spacing.s8)
            Text(name)
                .font(.select.titleLarge)
                .foregroundStyle(.select.textPrimary)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            if context.viewState.isEncrypted {
                Label(SL10n.a11ySelectEncrypted, systemImage: "lock.fill")
                    .font(.select.caption)
                    .foregroundStyle(.select.textSecondary)
            }
        }
        .frame(maxWidth: .infinity)
    }
    
    private var actions: some View {
        HStack(spacing: Spacing.s8) {
            if context.viewState.canJoinCall {
                ActionTile(title: SL10n.actionSelectCall, image: SelectIconView(.videoCamera, size: 24)) {
                    context.send(viewAction: .processTapCall(isVoiceCall: false))
                }
            }
            ActionTile(title: context.viewState.areNotificationsMuted ? SL10n.actionSelectUnmute : SL10n.actionSelectMute,
                       image: SelectIconView(context.viewState.areNotificationsMuted ? .bell : .bellSlash, size: 24)) {
                context.send(viewAction: .processToggleMuteNotifications)
            }
            .disabled(context.viewState.isProcessingMuteToggleAction)
            if let recipient {
                if recipient.isIgnored {
                    ActionTile(title: SL10n.actionSelectUnblock, image: Image(systemName: "nosign")) {
                        context.send(viewAction: .processTapUnignore)
                    }
                } else {
                    ActionTile(title: SL10n.actionSelectBlock, image: Image(systemName: "nosign"), isDanger: true) {
                        context.send(viewAction: .processTapIgnore)
                    }
                }
            }
        }
        .disabled(context.viewState.isProcessingIgnoreRequest)
    }
    
    private var list: some View {
        VStack(spacing: 0) {
            SelectListRow(title: SL10n.screenSelectDmDetailsMedia, accessory: .chevron) {
                context.send(viewAction: .processTapMediaEvents)
            }
            if context.viewState.reportRoomEnabled {
                SelectListRow(title: SL10n.actionSelectReport, style: .danger) {
                    context.send(viewAction: .processTapReport)
                }
            }
        }
        .background(.select.bgCard, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }
}

/// An action under the profile header (Figma: «Написать», «Пожаловаться», «Заблокировать»).
private struct ActionTile<Icon: View>: View {
    let title: String
    let image: Icon
    var isDanger = false
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: Spacing.s4) {
                image
                    .frame(height: 24)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.select.captionEmphasis)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(isDanger ? Color.select.danger : Color.select.textPrimary)
            .frame(maxWidth: .infinity, minHeight: 64)
            .background(.select.bgSecondary, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Previews

struct SelectRoomDetailsScreen_Previews: PreviewProvider, TestablePreview {
    static let viewModel = makeViewModel()
    
    static var previews: some View {
        NavigationStack {
            SelectRoomDetailsScreen(context: viewModel.context)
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
