//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A group's details for a member (Figma «Информация о группе», «Покинуть группу»): name, type, description and
/// members, mute, media, leaving after a confirmation. The admin's screen comes with the group tools (P4.4).
struct SelectGroupInfoScreen: View {
    @Bindable var context: RoomDetailsScreenViewModel.Context
    /// The backend's view of the group, when the catalogue or «Мои запросы» opened it.
    let group: SelectGroupSummary?
    
    @State private var isConfirmingLeave = false
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s16) {
                header
                actions
                list
            }
            .padding(Spacing.s16)
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .alert(item: $context.alertInfo)
        .sheet(isPresented: $isConfirmingLeave) {
            SelectBottomSheet(title: SL10n.screenSelectGroupLeaveTitle, message: SL10n.screenSelectGroupLeaveMessage) {
                Button(SL10n.actionSelectLeave) {
                    isConfirmingLeave = false
                    context.send(viewAction: .confirmLeave)
                }
                .buttonStyle(.select(.danger, fillsWidth: true))
                .padding(.top, Spacing.s16)
                Button(SL10n.actionSelectCancel) { isConfirmingLeave = false }
                    .buttonStyle(.select(.secondary, fillsWidth: true))
            }
            .presentationDetents([.height(280)])
            .presentationBackground(.clear)
        }
    }
    
    private var name: String {
        group?.name ?? context.viewState.details.name ?? ""
    }
    
    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.s8) {
            RoomAvatarImage(avatar: context.viewState.details.avatar,
                            avatarSize: .room(on: .details),
                            mediaProvider: context.mediaProvider)
                .accessibilityHidden(true)
                .frame(maxWidth: .infinity)
            Text(name)
                .font(.select.titleLarge)
                .foregroundStyle(.select.textPrimary)
                .accessibilityAddTraits(.isHeader)
            if let group {
                Text(group.kind == .open ? SL10n.screenSelectGroupKindOpenFull : SL10n.screenSelectGroupKindClosedFull)
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textSecondary)
            }
            if let description = group?.description ?? context.viewState.topic.map(String.init) {
                VStack(alignment: .leading, spacing: Spacing.s4) {
                    Text(SL10n.screenSelectGroupDescription)
                        .font(.select.bodyEmphasis)
                    Text(description)
                        .font(.select.body)
                }
                .foregroundStyle(.select.textPrimary)
                .padding(.top, Spacing.s8)
            }
            Text(SL10n.screenSelectGroupMembers(group?.memberCount ?? context.viewState.joinedMembersCount))
                .font(.select.bodySecondary)
                .foregroundStyle(.select.textSecondary)
        }
    }
    
    private var actions: some View {
        Button {
            context.send(viewAction: .processToggleMuteNotifications)
        } label: {
            Label(context.viewState.areNotificationsMuted ? SL10n.actionSelectUnmute : SL10n.actionSelectMute,
                  systemImage: context.viewState.areNotificationsMuted ? "bell" : "bell.slash")
                .font(.select.bodyEmphasis)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(.select.bgSecondary, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(context.viewState.isProcessingMuteToggleAction)
    }
    
    private var list: some View {
        VStack(spacing: 0) {
            SelectListRow(title: SL10n.screenSelectDmDetailsMedia, accessory: .chevron) {
                context.send(viewAction: .processTapMediaEvents)
            }
            SelectListRow(title: SL10n.actionSelectLeaveGroup, style: .danger) {
                isConfirmingLeave = true
            }
        }
        .background(.select.bgCard, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }
}

// MARK: - Previews

struct SelectGroupInfoScreen_Previews: PreviewProvider, TestablePreview {
    static let viewModel = makeViewModel()
    
    static var previews: some View {
        NavigationStack {
            SelectGroupInfoScreen(context: viewModel.context,
                                  group: SelectGroupSummary(groupID: "group", roomID: "group", kind: .open, name: "Москва — общий чат", cityID: "moscow",
                                                            description: "Общий чат для тех, кто живёт в Москве и любит встречаться за столом.",
                                                            memberCount: 1548, myStatus: .joined))
        }
        .snapshotPreferences(expect: viewModel.context.observe(\.viewState.permalink).map { $0 != nil })
    }
    
    static func makeViewModel() -> RoomDetailsScreenViewModel {
        let roomProxy = JoinedRoomProxyMock(.init(id: "group", name: "Москва — общий чат", isEncrypted: true, members: [.mockMe, .mockAlice]))
        return RoomDetailsScreenViewModel(roomProxy: roomProxy,
                                          userSession: UserSessionMock(.init(clientProxy: ClientProxyMock(.init()))),
                                          analyticsService: AnalyticsServiceMock(.init()),
                                          userIndicatorController: UserIndicatorControllerMock(),
                                          notificationSettingsProxy: NotificationSettingsProxyMock(with: .init()),
                                          attributedStringBuilder: AttributedStringBuilder(mentionBuilder: MentionBuilder()))
    }
}
