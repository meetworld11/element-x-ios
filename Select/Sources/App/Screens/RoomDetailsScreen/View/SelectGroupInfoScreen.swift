//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A group's details for a member (Figma «Информация о группе» 1:3232, «Покинуть группу» 1:3291): the cover, name,
/// city, type and description, the members, notifications, media, leaving after a confirmation.
struct SelectGroupInfoScreen: View {
    @Bindable var context: RoomDetailsScreenViewModel.Context
    let runtime: SelectRuntime
    /// The backend's view of the group, when the catalogue or «Мои запросы» opened it.
    let group: SelectGroupSummary?
    /// The group's city, once a screen with cities loaded them.
    var cityName: String?
    
    @State private var isConfirmingLeave = false
    @State private var isShowingMembers = false
    /// The member whose profile opens once the list is gone.
    @State private var openedMemberID: String?
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s32) {
                header
                if let description = group?.description ?? context.viewState.topic.map({ String($0.characters) }) {
                    VStack(alignment: .leading, spacing: Spacing.s12) {
                        Text(SL10n.screenSelectGroupDescription)
                            .font(.select.bodyEmphasis)
                            .accessibilityAddTraits(.isHeader)
                        Text(description)
                            .font(.select.body)
                            .lineSpacing(Spacing.s2)
                    }
                    .foregroundStyle(.select.textPrimary)
                }
                list
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Spacing.s16)
            .padding(.bottom, Spacing.s8)
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .alert(item: $context.alertInfo)
        .sheet(isPresented: $isShowingMembers) {
            guard let openedMemberID else { return }
            self.openedMemberID = nil
            runtime.openRoute?(.roomMemberDetails(userID: openedMemberID))
        } content: {
            SelectGroupMembersSheet(roomID: context.viewState.details.id, session: runtime.sessionContext) { member in
                openedMemberID = member.id
                isShowingMembers = false
            } onClose: {
                isShowingMembers = false
            }
        }
        .selectBottomSheet(isPresented: $isConfirmingLeave) {
            SelectLeaveGroupSheet {
                isConfirmingLeave = false
                context.send(viewAction: .confirmLeave)
            } onCancel: {
                isConfirmingLeave = false
            }
        }
    }
    
    private var name: String {
        group?.name ?? context.viewState.details.name ?? ""
    }
    
    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.s20) {
            SelectRemoteImage(url: group?.cover ?? context.viewState.details.avatar.selectURL, name: name, mediaProvider: context.mediaProvider,
                              width: nil, height: 176, cornerRadius: Radius.card)
            VStack(alignment: .leading, spacing: Spacing.s4) {
                SelectScreenTitle(title: name)
                if let cityName {
                    Text(cityName)
                        .font(.select.body)
                        .foregroundStyle(.select.textSecondary)
                }
                if let group {
                    HStack(spacing: Spacing.s6) {
                        SelectIconView(group.kind == .open ? .globe : .lock, size: 18, relativeTo: .subheadline)
                            .foregroundStyle(.select.accent)
                        Text(group.kind == .open ? SL10n.screenSelectGroupKindOpenFull : SL10n.screenSelectGroupKindClosedFull)
                            .font(.select.bodySecondary)
                            .foregroundStyle(.select.textPrimary)
                    }
                    .padding(.top, Spacing.s4)
                }
            }
        }
    }
    
    /// Rows on the screen's background with a line above each, as in Figma.
    private var list: some View {
        VStack(spacing: 0) {
            SelectDivider()
            // Our own list: the upstream one would show the bot (AC-C18).
            Button { isShowingMembers = true } label: {
                HStack(spacing: Spacing.s4) {
                    Text(SL10n.screenSelectGroupManagementMembers)
                        .foregroundStyle(.select.textPrimary)
                    Text(verbatim: "· \((group?.memberCount ?? context.viewState.joinedMembersCount).formatted())")
                        .foregroundStyle(.select.textSecondary)
                    Spacer(minLength: 0)
                    SelectIconView(.caretRight, size: 20)
                        .foregroundStyle(.select.textSecondary)
                }
                .infoRow()
            }
            SelectDivider()
            Toggle(SL10n.screenSelectSettingsNotifications, isOn: areNotificationsOn)
                .toggleStyle(.selectSwitch)
                .foregroundStyle(.select.textPrimary)
                .disabled(context.viewState.isProcessingMuteToggleAction)
                .infoRow()
            SelectDivider()
            Button { context.send(viewAction: .processTapMediaEvents) } label: {
                HStack(spacing: Spacing.s12) {
                    Text(SL10n.screenSelectDmDetailsMedia)
                        .foregroundStyle(.select.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    SelectIconView(.caretRight, size: 20)
                        .foregroundStyle(.select.textSecondary)
                }
                .infoRow()
            }
            SelectDivider()
            Button { isConfirmingLeave = true } label: {
                HStack(spacing: Spacing.s12) {
                    SelectIconView(.signOut, size: 22)
                    Text(SL10n.actionSelectLeaveGroup)
                }
                .foregroundStyle(.select.danger)
                .infoRow()
            }
            .padding(.top, Spacing.s24)
        }
        .font(.select.body)
        .buttonStyle(.plain)
    }
    
    private var areNotificationsOn: Binding<Bool> {
        Binding { !context.viewState.areNotificationsMuted } set: { _ in
            context.send(viewAction: .processToggleMuteNotifications)
        }
    }
}

private extension View {
    func infoRow() -> some View {
        frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .contentShape(Rectangle())
    }
}

/// Confirms leaving the group.
struct SelectLeaveGroupSheet: View {
    let onLeave: () -> Void
    let onCancel: () -> Void
    
    var body: some View {
        SelectBottomSheet(title: SL10n.screenSelectGroupLeaveTitle, message: SL10n.screenSelectGroupLeaveMessage, messageFont: .select.body, messageTopPadding: Spacing.s4) {
            VStack(spacing: Spacing.s8) {
                Button(SL10n.actionSelectLeave, action: onLeave)
                    .buttonStyle(.select(.danger, fillsWidth: true))
                Button(SL10n.actionSelectCancel, action: onCancel)
                    .buttonStyle(.select(.secondary, fillsWidth: true))
            }
            .padding(.top, Spacing.s32)
        }
    }
}

// MARK: - Previews

struct SelectGroupInfoScreen_Previews: PreviewProvider, TestablePreview {
    static let viewModel = makeViewModel()
    static let description = """
    Общий чат для тех, кто живёт в Москве и любит встречаться за столом. Ужины по центру, прогулки по выходным и новые знакомства без лишних формальностей.
    
    Правила простые: уважайте друг друга, не публикуйте чужие контакты без спроса и предупреждайте, если не сможете прийти на записанную встречу.
    """
    
    static var previews: some View {
        NavigationStack {
            SelectGroupInfoScreen(context: viewModel.context,
                                  runtime: SelectRuntime(),
                                  group: SelectGroupSummary(groupID: "group", roomID: "group", kind: .open, name: "Москва — общий чат", cityID: "moscow",
                                                            description: description,
                                                            cover: .mockMXCImage, memberCount: 214, myStatus: .joined),
                                  cityName: "Москва")
        }
        .snapshotPreferences(expect: viewModel.context.observe(\.viewState.permalink).map { $0 != nil })
        .previewDisplayName("Group")
        
        SelectLeaveGroupSheet(onLeave: { }, onCancel: { })
            .previewLayout(.sizeThatFits)
            .previewDisplayName("Leave")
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
