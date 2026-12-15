//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import SwiftUI

/// Replaces the upstream `HomeScreen` (Figma «Список чатов» 1:191: pinned 1:5060, swipes, long press 1:4797,
/// empty 1:3528, search 1:4643), behind the mandatory recovery key gate.
///
/// Rooms, search and opening a room stay upstream; pinning (the upstream favourite), muting and hiding are Select's.
struct SelectHomeScreen: View {
    @ObservedObject var context: HomeScreenViewModel.Context
    let runtime: SelectRuntime
    @State var listModel: SelectChatListModel
    
    var body: some View {
        VStack(spacing: 0) {
            SelectNavigationBar(style: .largeTitle(SL10n.screenSelectTabChats,
                                                   action: .init(icon: .plusCircle, label: SL10n.actionSelectNewChat) {
                                                       context.send(viewAction: .startChat)
                                                   }))
                                                   .accessibilityIdentifier(SelectA11yIdentifiers.homeScreen)
            SelectSearchField(prompt: SL10n.commonSelectSearch, text: $context.searchQuery)
                .padding(.horizontal, Spacing.s16)
                .padding(.bottom, Spacing.s8)
            content
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .alert(item: $context.alertInfo)
        .onAppear { context.send(viewAction: .screenAppeared) }
        .selectRecoveryGate(runtime.sessionContext?.sessionSecurityState) { action in
            context.send(viewAction: Self.viewAction(for: action))
        }
    }
    
    @ViewBuilder
    private var content: some View {
        let sections = listModel.sections(of: context.viewState.visibleRooms)
        if context.viewState.roomListMode == .empty, context.searchQuery.isEmpty {
            VStack(spacing: Spacing.s16) {
                SelectEmptyState(icon: .chatsCircle, title: SL10n.screenSelectChatsEmptyTitle, message: SL10n.screenSelectChatsEmptyMessage)
                Button(SL10n.actionSelectOpenGroups) {
                    runtime.selectTab?(.groups)
                }
                .buttonStyle(.select())
            }
            .frame(maxHeight: .infinity)
        } else {
            List {
                if !sections.pinned.isEmpty {
                    Section {
                        rows(sections.pinned)
                    } header: {
                        SelectSectionHeader(title: SL10n.screenSelectChatsPinned)
                            .accessibilityIdentifier(SelectA11yIdentifiers.homePinnedHeader)
                    }
                }
                Section {
                    rows(sections.others)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .redacted(reason: context.viewState.roomListMode == .skeletons ? .placeholder : [])
        }
    }
    
    private func rows(_ rows: [SelectChatListRow]) -> some View {
        ForEach(rows) { row in
            Button {
                if let roomID = row.room.roomID {
                    context.send(viewAction: .selectRoom(roomIdentifier: roomID))
                }
            } label: {
                SelectChatRow(name: row.room.name,
                              lastMessage: row.room.displayedLastMessage.map { String($0.characters) } ?? "",
                              time: row.room.timestamp ?? "",
                              unreadCount: Int(row.room.badges.notificationCount),
                              isPinned: row.isPinned,
                              isMuted: row.isMuted) {
                    RoomAvatarImage(avatar: row.room.avatar, avatarSize: .room(on: .chats), mediaProvider: context.mediaProvider)
                }
            }
            .buttonStyle(.plain)
            .listRowInsets(EdgeInsets())
            .listRowSeparator(.hidden)
            .listRowBackground(Color.select.bgScreen)
            .accessibilityIdentifier(SelectA11yIdentifiers.chatRow(row.room.name))
            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                Button(SL10n.actionSelectHide) { hide(row) }
                    .tint(.select.danger)
                Button(row.isMuted ? SL10n.actionSelectUnmute : SL10n.actionSelectMute) { toggleMute(row) }
                    .tint(.select.textSecondary)
                Button(row.isPinned ? SL10n.actionSelectUnpin : SL10n.actionSelectPin) { togglePin(row) }
                    .tint(.select.accent)
            }
            .contextMenu {
                Button(row.isPinned ? SL10n.actionSelectUnpin : SL10n.actionSelectPin) { togglePin(row) }
                Button(row.isMuted ? SL10n.actionSelectUnmute : SL10n.actionSelectMute) { toggleMute(row) }
                if row.room.badges.isDotShown, let roomID = row.room.roomID {
                    Button(SL10n.actionSelectMarkAsRead) { context.send(viewAction: .markRoomAsRead(roomIdentifier: roomID)) }
                }
                Button(SL10n.actionSelectHide, role: .destructive) { hide(row) }
            }
        }
    }
    
    private func togglePin(_ row: SelectChatListRow) {
        guard let roomID = row.room.roomID else { return }
        listModel.setPinned(!row.isPinned, roomID: row.room.id)
        context.send(viewAction: .markRoomAsFavourite(roomIdentifier: roomID, isFavourite: !row.isPinned))
    }
    
    private func toggleMute(_ row: SelectChatListRow) {
        Task { await listModel.setMuted(!row.isMuted, roomID: row.room.id) }
    }
    
    private func hide(_ row: SelectChatListRow) {
        listModel.hide(row.room)
    }
    
    /// The upstream action behind a choice on the recovery key gate.
    static func viewAction(for action: SelectRecoveryGateAction) -> HomeScreenViewAction {
        switch action {
        case .setUpRecovery: .setupRecovery
        case .confirmRecoveryKey: .confirmRecoveryKey
        case .resetEncryption: .resetEncryption
        }
    }
}

// MARK: - Previews

struct SelectHomeScreen_Previews: PreviewProvider, TestablePreview {
    static let loadedViewModel = viewModel(.loaded(.mockRooms))
    static let emptyViewModel = viewModel(.loaded([]))
    static let pinnedModel = {
        let model = SelectChatListModel(userID: "@alice:select.test", userDefaults: UserDefaults(suiteName: "select.previews") ?? .standard, notificationSettings: nil)
        if let roomID = [RoomSummary].mockRooms.dropFirst().first?.id {
            model.setPinned(true, roomID: roomID)
        }
        return model
    }()
    
    static var previews: some View {
        SelectHomeScreen(context: loadedViewModel.context, runtime: SelectRuntime(), listModel: pinnedModel)
            .snapshotPreferences(expect: loadedViewModel.context.$viewState.map { $0.roomListMode == .rooms })
            .previewDisplayName("Chats")
        SelectHomeScreen(context: emptyViewModel.context, runtime: SelectRuntime(), listModel: makeListModel())
            .snapshotPreferences(expect: emptyViewModel.context.$viewState.map { $0.roomListMode == .empty })
            .previewDisplayName("Empty")
    }
    
    static func makeListModel() -> SelectChatListModel {
        SelectChatListModel(userID: "@alice:select.test", userDefaults: UserDefaults(suiteName: "select.previews.empty") ?? .standard, notificationSettings: nil)
    }
    
    static func viewModel(_ state: RoomSummaryProviderMockConfigurationState) -> HomeScreenViewModel {
        let clientProxy = ClientProxyMock(.init(userID: "@alice:select.test", roomSummaryProvider: RoomSummaryProviderMock(.init(state: state))))
        let userSession = UserSessionMock(.init(clientProxy: clientProxy))
        return HomeScreenViewModel(userSession: userSession,
                                   availableSessionsPublisher: .init([.init(userSession: userSession)]),
                                   selectedRoomPublisher: CurrentValueSubject<String?, Never>(nil).asCurrentValuePublisher(),
                                   analyticsService: AnalyticsServiceMock(.init()),
                                   bugReportService: BugReportServiceMock(.init()),
                                   userIndicatorController: UserIndicatorControllerMock())
    }
}
