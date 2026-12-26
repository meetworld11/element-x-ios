//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A group's details for a member: the cover with the name, type and city, the chat, notifications and media, the
/// description, the members, leaving after a confirmation.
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
            VStack(spacing: Spacing.s16) {
                SelectGroupHero(name: name, details: details, coverURL: group?.cover ?? context.viewState.details.avatar.selectURL,
                                mediaProvider: context.mediaProvider)
                Group {
                    actions
                    if let description = group?.description ?? context.viewState.topic.map({ String($0.characters) }) {
                        SelectGroupDescription(text: description)
                    }
                    // Our own list: the upstream one would show the bot (AC-C18).
                    SelectListRow(title: SL10n.screenSelectGroupManagementMembers, icon: .usersThree,
                                  accessory: .detail((group?.memberCount ?? context.viewState.joinedMembersCount).formatted())) {
                        isShowingMembers = true
                    }
                    .selectCard()
                    SelectListRow(title: SL10n.actionSelectLeaveGroup, style: .danger) { isConfirmingLeave = true }
                        .selectCard()
                }
                .padding(.horizontal, Spacing.s16)
            }
            .padding(.bottom, Spacing.s16)
        }
        .ignoresSafeArea(edges: .top)
        .background(Color.select.bgGrouped)
        .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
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
        .selectConfirmation(SL10n.screenSelectGroupLeaveTitle,
                            isPresented: $isConfirmingLeave,
                            message: SL10n.screenSelectGroupLeaveMessage,
                            actionTitle: SL10n.actionSelectLeave) {
            context.send(viewAction: .confirmLeave)
        }
    }
    
    private var name: String {
        group?.name ?? context.viewState.details.name ?? ""
    }
    
    /// «Открытая группа · Москва».
    private var details: String {
        let kind = group.map { $0.kind == .open ? SL10n.screenSelectGroupKindOpenFull : SL10n.screenSelectGroupKindClosedFull }
        return [kind, cityName].compactMap(\.self).joined(separator: " · ")
    }
    
    private var actions: some View {
        SelectButtonRow {
            SelectActionTile(title: SL10n.actionSelectOpenChat, icon: .chatCircleTextFill, kind: .prominent) {
                // The details may be open without the chat below them.
                runtime.openRoute?(.room(roomID: context.viewState.details.id, via: []))
            }
            SelectActionTile(title: context.viewState.areNotificationsMuted ? SL10n.actionSelectUnmute : SL10n.actionSelectMute,
                             icon: context.viewState.areNotificationsMuted ? .bell : .bellSlash) {
                context.send(viewAction: .processToggleMuteNotifications)
            }
            .disabled(context.viewState.isProcessingMuteToggleAction)
            SelectActionTile(title: SL10n.screenSelectDmDetailsMedia, icon: .photo) {
                context.send(viewAction: .processTapMediaEvents)
            }
        }
    }
}

/// The description in a card, cut to a few lines until «Ещё».
private struct SelectGroupDescription: View {
    let text: String
    
    @State private var isExpanded = false
    @State private var shownHeight: CGFloat = 0
    @State private var fullHeight: CGFloat = 0
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            Text(SL10n.screenSelectGroupDescription)
                .font(.select.caption)
                .foregroundStyle(.select.textSecondary)
                .accessibilityAddTraits(.isHeader)
            Text(text)
                .lineLimit(isExpanded ? nil : 3)
                .frame(maxWidth: .infinity, alignment: .leading)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { shownHeight = $0 }
                .background(alignment: .top) {
                    // Measures the whole text at the same width.
                    Text(text)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .hidden()
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { fullHeight = $0 }
                }
                .font(.select.body)
                .foregroundStyle(.select.textPrimary)
            // Half a point is only the rounding.
            if !isExpanded, fullHeight > shownHeight + 0.5 {
                SelectHeaderButton(title: SL10n.actionSelectMore, font: .select.bodyEmphasis) {
                    withSelectAnimation { isExpanded = true }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s14)
        .selectCard()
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
