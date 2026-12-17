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
    @State private var visibleRows = SelectVisibleRows()
    
    var body: some View {
        VStack(spacing: 0) {
            SelectNavigationBar(style: .largeTitle(SL10n.screenSelectTabChats,
                                                   action: .init(icon: .plusCircle, label: SL10n.actionSelectNewChat) {
                                                       context.send(viewAction: .startChat)
                                                   }))
                                                   .accessibilityIdentifier(SelectA11yIdentifiers.homeScreen)
            SelectSearchField(prompt: SL10n.commonSelectSearch, text: searchQuery)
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
        let sections = listModel.sections(of: context.viewState.visibleRooms, isSearching: isSearching)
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
            .onChange(of: context.viewState.visibleRooms) { sendVisibleRange() }
            .onChange(of: isSearching) { sendVisibleRange() }
        }
    }
    
    private var isSearching: Bool {
        !context.searchQuery.isEmpty
    }
    
    /// Upstream filters only while its search field is focused; the Select field has no focus of its own, so a query counts as one.
    private var searchQuery: Binding<String> {
        Binding(get: { context.searchQuery },
                set: { Self.setSearchQuery($0, in: context) })
    }
    
    static func setSearchQuery(_ query: String, in context: HomeScreenViewModel.Context) {
        context.searchQuery = query
        context.isSearchFieldFocused = !query.isEmpty
    }
    
    /// Tells the room list which rooms are on screen so it loads the next ones; a search shows its own filtered list.
    private func sendVisibleRange() {
        guard !isSearching, let range = visibleRows.range(in: context.viewState.visibleRooms) else { return }
        context.send(viewAction: .updateVisibleItemRange(range))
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
                    SelectRemoteImage(url: row.room.avatar.selectURL, name: row.room.name, mediaProvider: context.mediaProvider,
                                      width: 56, height: 56, cornerRadius: Radius.avatar)
                }
            }
            .buttonStyle(.plain)
            .listRowInsets(EdgeInsets())
            .listRowSeparator(.hidden)
            .listRowBackground(Color.select.bgScreen)
            .accessibilityIdentifier(SelectA11yIdentifiers.chatRow(row.room.name))
            .onAppear {
                visibleRows.appeared(row.room.id)
                sendVisibleRange()
            }
            .onDisappear {
                visibleRows.disappeared(row.room.id)
                sendVisibleRange()
            }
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
    static let commonChat = room("Москва — общий чат", message: "Ольга: Ужин сегодня в 21:00, центр", time: "12:41", unreadCount: 3)
    static let anna = room("Анна Смирнова", isDirect: true, message: "Договорились, буду в 19:30", time: "12:20")
    static let dmitry = room("Дмитрий Орлов", isDirect: true)
    static let dinners = room("Ужины в центре", message: "Пятница, 20:00, бронь на 6", time: "Вчера")
    static let otherChats = [room("Санкт-Петербург — выходные", message: "Маша: Кто в субботу на Фонтанке?", time: "Пн"),
                             room("Ольга Соколова", isDirect: true, message: "Спасибо за рекомендацию ресторана", time: "Пн"),
                             room("Лондон — вечерние встречи", message: "Ставлю в список на пятницу, 19:00", time: "09:15", unreadCount: 1)]
    
    static let chatsViewModel = viewModel(rooms: [commonChat, anna, dmitry, dinners] + otherChats)
    static let darkChatsViewModel = viewModel(rooms: [commonChat, anna, dinners] + otherChats)
    static let pinnedViewModel = viewModel(rooms: [
        room("Москва — общий чат", message: "Ольга: Ужин сегодня в 21:00, центр", time: "12:41", unreadCount: 3, isPinned: true),
        room("Анна Смирнова", isDirect: true, message: "Договорились, буду в 19:30", time: "12:20", isPinned: true),
        dmitry, dinners
    ] + otherChats)
    static let mutedViewModel = viewModel(rooms: [
        room("Москва — общий чат", message: "Ольга: Ужин сегодня в 21:00, центр", time: "12:41", unreadCount: 3, isMuted: true),
        anna, dmitry, dinners
    ] + otherChats)
    static let searchViewModel = viewModel(rooms: [
        dinners,
        room("Екатерина Соколова", isDirect: true, message: "Ужин сегодня в 21:00", time: "10:14"),
        commonChat, anna
    ] + otherChats, searchQuery: "Ужин")
    static let emptyViewModel = emptyListViewModel()
    
    static var previews: some View {
        screen(chatsViewModel)
            .previewLayout(.fixed(width: 402, height: 977))
            .previewDisplayName("Chats")
        screen(darkChatsViewModel)
            .previewLayout(.fixed(width: 402, height: 887))
            .previewDisplayName("Chats dark")
        screen(pinnedViewModel)
            .previewLayout(.fixed(width: 402, height: 1001))
            .previewDisplayName("Pinned")
        screen(mutedViewModel)
            .previewLayout(.fixed(width: 402, height: 977))
            .previewDisplayName("Muted")
        screen(searchViewModel)
            .previewDisplayName("Search")
        screen(emptyViewModel)
            .snapshotPreferences(expect: emptyViewModel.context.$viewState.map { $0.roomListMode == .empty })
            .previewDisplayName("Empty")
    }
    
    static func screen(_ viewModel: HomeScreenViewModelType) -> SelectHomeScreen {
        SelectHomeScreen(context: viewModel.context, runtime: SelectRuntime(), listModel: makeListModel())
    }
    
    static func makeListModel() -> SelectChatListModel {
        SelectChatListModel(userID: "@alice:select.test", userDefaults: UserDefaults(suiteName: "select.previews.empty") ?? .standard, notificationSettings: nil)
    }
    
    /// A list with fixed times: `HomeScreenViewModel` formats them relative to today.
    static func viewModel(rooms: [HomeScreenRoom], searchQuery: String = "") -> HomeScreenViewModelType {
        HomeScreenViewModelType(initialViewState: HomeScreenViewState(userProfile: UserProfile(userID: "@alice:select.test"),
                                                                      rooms: rooms,
                                                                      roomListMode: .rooms,
                                                                      bindings: .init(filtersState: .init(userSettings: .mock()), searchQuery: searchQuery)))
    }
    
    static func emptyListViewModel() -> HomeScreenViewModel {
        let clientProxy = ClientProxyMock(.init(userID: "@alice:select.test", roomSummaryProvider: RoomSummaryProviderMock(.init(state: .loaded([])))))
        let userSession = UserSessionMock(.init(clientProxy: clientProxy))
        return HomeScreenViewModel(userSession: userSession,
                                   availableSessionsPublisher: .init([.init(userSession: userSession)]),
                                   selectedRoomPublisher: CurrentValueSubject<String?, Never>(nil).asCurrentValuePublisher(),
                                   analyticsService: AnalyticsServiceMock(.init()),
                                   bugReportService: BugReportServiceMock(.init()),
                                   userIndicatorController: UserIndicatorControllerMock())
    }
    
    static func room(_ name: String,
                     isDirect: Bool = false,
                     message: String? = nil,
                     time: String? = nil,
                     unreadCount: UInt = 0,
                     isPinned: Bool = false,
                     isMuted: Bool = false) -> HomeScreenRoom {
        HomeScreenRoom(id: name,
                       roomID: name,
                       type: .room,
                       badges: .init(isDotShown: unreadCount > 0, notificationCount: unreadCount, isMentionShown: false, isMuteShown: isMuted, callBadgeType: .none),
                       name: name,
                       isDirect: isDirect,
                       isHighlighted: unreadCount > 0 && !isMuted,
                       isFavourite: isPinned,
                       timestamp: time,
                       lastMessage: message.map { AttributedString($0) },
                       lastMessageState: nil,
                       avatar: isDirect ? .heroes([UserProfile(userID: name, displayName: name)]) : .room(id: name, name: name, avatarURL: nil),
                       statusEmoji: nil,
                       canonicalAlias: nil,
                       isTombstoned: false)
    }
}
