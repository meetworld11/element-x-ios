//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import SwiftUI

/// Replaces the upstream `HomeScreen` (Figma «Список чатов» 1:191: pinned 1:5060, swipes, long press 1:4797,
/// empty 1:3528 and 1:3576, search 1:4643, an admin's 1:3034), behind the mandatory recovery key gate.
///
/// Rooms, search and opening a room stay upstream; pinning (the upstream favourite), muting, hiding and the cities are Select's.
struct SelectHomeScreen: View {
    private enum CitySheet: Identifiable {
        case cities
        case myCities
        
        var id: Self {
            self
        }
    }
    
    @ObservedObject var context: HomeScreenViewModel.Context
    let runtime: SelectRuntime
    @State var listModel: SelectChatListModel
    /// `nil` without a session.
    @State var cities: SelectCitiesModel?
    /// `nil` without a session.
    @State var contactsAccess: SelectContactsAccessModel?
    @State private var visibleRows = SelectVisibleRows()
    @State private var citySheet: CitySheet?
    @FocusState private var isSearchFocused: Bool
    
    var body: some View {
        VStack(spacing: 0) {
            if !showsSearchOnly {
                SelectNavigationBar(style: .title(SL10n.screenSelectTabChats,
                                                  action: .init(icon: .plusCircle, label: SL10n.actionSelectNewChat) {
                                                      context.send(viewAction: .startChat)
                                                  }))
                                                  .accessibilityIdentifier(SelectA11yIdentifiers.homeScreen)
            }
            searchBar
            // These scroll with the chats at the accessibility sizes, where they would leave no room for them.
            SelectTextSizeGate(.regular) {
                createGroupRow
                    .padding(.top, Spacing.s8)
                cityFilter
                    .padding(.top, Spacing.s16)
            }
            content
        }
        .background(Color.select.bgScreen)
        // A large title of the hidden bar would still take part in the scroll and jerk its return.
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .navigationBar)
        .alert(item: $context.alertInfo)
        .selectSheet(item: $citySheet, height: SelectCityPickerSheet.height, background: .select.bgScreen) { sheet in
            if let cities {
                switch sheet {
                case .cities: SelectCityPickerSheet(model: cities)
                case .myCities: SelectMyCitiesSheet(model: cities) { citySheet = .cities }
                }
            }
        }
        .onAppear { context.send(viewAction: .screenAppeared) }
        .task {
            await cities?.load()
            if let names = cities?.names, !names.isEmpty {
                runtime.cityNames = names
            }
        }
        .task { await listModel.loadGroups(for: context.viewState.visibleRooms, runtime: runtime, isAppearing: true) }
        .onChange(of: context.viewState.visibleRooms) { _, rooms in
            sendVisibleRange()
            listModel.dropConfirmedOverrides(for: rooms)
            Task { await listModel.loadGroups(for: rooms, runtime: runtime) }
        }
        .onChange(of: isSearching) { sendVisibleRange() }
        .onChange(of: cityID) { sendVisibleRange() }
        .selectContactsAccess(contactsAccess, runtime: runtime)
        .selectRecoveryGate(runtime.sessionContext?.sessionSecurityState) { action in
            context.send(viewAction: Self.viewAction(for: action))
        }
    }
    
    private var searchBar: some View {
        HStack(spacing: Spacing.s12) {
            SelectSearchField(prompt: SL10n.commonSelectSearch, text: searchQuery)
                .focused($isSearchFocused)
            if showsSearchOnly {
                SelectHeaderButton(title: SL10n.actionSelectCancel) {
                    searchQuery.wrappedValue = ""
                    isSearchFocused = false
                }
                .buttonStyle(.plain)
                .fixedSize()
                // The tap area is taller than the field and must not stretch the bar.
                .padding(.vertical, -Spacing.s2)
            }
        }
        .padding(.horizontal, Spacing.s16)
    }
    
    /// The admin's way to a new group (Figma 1:3034), the same as in «Группы» and «Мои группы».
    @ViewBuilder
    private var createGroupRow: some View {
        if showsCreateGroup {
            Button { runtime.createGroup?() } label: {
                HStack(spacing: Spacing.s12) {
                    SelectIconBackdrop(.usersThree, size: 44)
                    Text(SL10n.actionSelectCreateGroup)
                        .font(.select.bodyEmphasis)
                        .foregroundStyle(.select.accent)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    SelectIconView(.caretRight, size: 20)
                        .foregroundStyle(.select.textSecondary)
                }
                .padding(.vertical, Spacing.s4)
                .padding(.horizontal, Spacing.s16)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(SelectA11yIdentifiers.homeCreateGroup)
        }
    }
    
    @ViewBuilder
    private var cityFilter: some View {
        if let cities, !showsSearchOnly {
            SelectHomeCityFilter(cities: cities, showsTabs: !hasNoChats) {
                citySheet = .cities
            } onEditMyCities: {
                citySheet = .myCities
            }
        }
    }
    
    @ViewBuilder
    private var content: some View {
        let sections = listModel.sections(of: context.viewState.visibleRooms, isSearching: isSearching, cityID: cityID, groups: runtime.knownGroups)
        if hasNoChats {
            emptyState(bottomPadding: Spacing.s16) {
                VStack(spacing: Spacing.s24) {
                    SelectEmptyState(icon: .chatsCircle,
                                     title: SL10n.screenSelectChatsEmptyTitle,
                                     message: SL10n.screenSelectChatsEmptyMessage,
                                     verticalPadding: 0)
                    Button(SL10n.actionSelectOpenGroups) {
                        runtime.selectTab?(.groups)
                    }
                    .buttonStyle(.select(size: .medium))
                }
            }
        } else if cityID != nil, !isSearching, sections.pinned.isEmpty, sections.others.isEmpty {
            emptyState(bottomPadding: Spacing.s32 + Spacing.s32) {
                emptyCity
            }
        } else {
            chatList(pinned: sections.pinned, others: sections.others)
        }
    }
    
    /// No groups in the city at all, or only none of the user's.
    @ViewBuilder
    private var emptyCity: some View {
        if cities?.isFilterCityEmpty == true {
            SelectEmptyState(icon: .usersThree, title: SL10n.screenSelectGroupsEmptyCityTitle, titleFont: .select.bodyEmphasis, verticalPadding: 0)
        } else {
            VStack(spacing: Spacing.s24) {
                SelectEmptyState(icon: .usersThree, title: SL10n.screenSelectChatsEmptyCityTitle, titleFont: .select.bodyEmphasis, verticalPadding: 0)
                Button(SL10n.actionSelectOpenGroups) {
                    runtime.selectTab?(.groups)
                }
                .buttonStyle(.select(size: .medium))
            }
        }
    }
    
    /// In the middle of what the header leaves, above `bottomPadding`; scrolls with the header's rows at the accessibility sizes.
    @ViewBuilder
    private func emptyState(bottomPadding: CGFloat, @ViewBuilder _ state: () -> some View) -> some View {
        SelectTextSizeGate(.accessibility) {
            ScrollView {
                VStack(spacing: Spacing.s32) {
                    createGroupRow
                    cityFilter
                    state()
                        .padding(.horizontal, Spacing.s16)
                }
                .padding(.vertical, Spacing.s12)
            }
        }
        SelectTextSizeGate(.regular) {
            state()
                .padding(.bottom, bottomPadding)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
    
    private func chatList(pinned: [SelectChatListRow], others: [SelectChatListRow]) -> some View {
        let lastID = (others.last ?? pinned.last)?.id
        return List {
            SelectTextSizeGate(.accessibility) {
                if showsCreateGroup {
                    createGroupRow
                        .padding(.bottom, Spacing.s12)
                        .chatListRow()
                }
                if cities != nil, !showsSearchOnly {
                    cityFilter
                        .padding(.bottom, Spacing.s12)
                        .chatListRow()
                }
            }
            if !pinned.isEmpty {
                SelectSectionHeader(title: SL10n.screenSelectChatsPinned, leadingPadding: 0)
                    .padding(.horizontal, Spacing.s16)
                    .padding(.bottom, Spacing.s4)
                    .accessibilityIdentifier(SelectA11yIdentifiers.homePinnedHeader)
                    .chatListRow()
                rows(pinned, lastID: lastID)
            }
            rows(others, lastID: lastID)
        }
        .listStyle(.plain)
        .scrollDismissesKeyboard(.interactively)
        .environment(\.defaultMinListRowHeight, 0)
        .contentMargins(.top, Spacing.s12, for: .scrollContent)
        .scrollContentBackground(.hidden)
        .redacted(reason: context.viewState.roomListMode == .skeletons ? .placeholder : [])
    }
    
    private var hasNoChats: Bool {
        context.viewState.roomListMode == .empty && !isSearching
    }
    
    private var showsCreateGroup: Bool {
        runtime.sessionContext?.role.value == .admin && !showsSearchOnly
    }
    
    /// `nil` from the moment the search has the focus: it hides the city, so it shows the chats of all of them.
    private var cityID: String? {
        showsSearchOnly ? nil : cities?.filterCityID
    }
    
    private var isSearching: Bool {
        !context.searchQuery.isEmpty
    }
    
    /// The search takes the place of the title and the city (Figma 1:4643).
    private var showsSearchOnly: Bool {
        isSearching || isSearchFocused
    }
    
    /// Upstream filters only while its search field is focused; a query counts as the focus of the Select field.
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
        guard !isSearching, let range = visibleRows.range(in: context.viewState.visibleRooms, isFilteredByCity: cityID != nil) else { return }
        context.send(viewAction: .updateVisibleItemRange(range))
    }
    
    /// The row with `lastID` has no line below.
    private func rows(_ rows: [SelectChatListRow], lastID: String?) -> some View {
        ForEach(rows) { row in
            Button {
                if let roomID = row.room.roomID {
                    context.send(viewAction: .selectRoom(roomIdentifier: roomID))
                }
            } label: {
                SelectChatRow(name: row.room.name,
                              lastMessage: row.room.displayedLastMessage.map { SelectModerationReason.localizedCodes(in: String($0.characters)) } ?? "",
                              time: row.room.timestamp ?? "",
                              unreadCount: Int(row.room.badges.notificationCount),
                              isPinned: row.isPinned,
                              isMuted: row.isMuted,
                              groupType: row.groupType,
                              showsDivider: row.id != lastID,
                              highlight: isSearching ? context.searchQuery : nil) {
                    SelectRemoteImage(url: row.room.avatar.selectURL, name: row.room.name, mediaProvider: context.mediaProvider,
                                      width: 56, height: 56, cornerRadius: Radius.avatar)
                }
            }
            .buttonStyle(.plain)
            .chatListRow()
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
                    .tint(SwipeTint.hide)
                Button(row.isMuted ? SL10n.actionSelectUnmute : SL10n.actionSelectMute) { toggleMute(row) }
                    .tint(SwipeTint.mute)
                Button(row.isPinned ? SL10n.actionSelectUnpin : SL10n.actionSelectPin) { togglePin(row) }
                    .tint(SwipeTint.pin)
            }
            .contextMenu {
                Button(row.isPinned ? SL10n.actionSelectUnpin : SL10n.actionSelectPin, systemImage: row.isPinned ? "pin.slash" : "pin") { togglePin(row) }
                Button(row.isMuted ? SL10n.actionSelectUnmute : SL10n.actionSelectMute, systemImage: row.isMuted ? "bell" : "bell.slash") { toggleMute(row) }
                if row.room.badges.isDotShown, let roomID = row.room.roomID {
                    Button(SL10n.actionSelectMarkAsRead, systemImage: "checkmark") { context.send(viewAction: .markRoomAsRead(roomIdentifier: roomID)) }
                }
                Button(SL10n.actionSelectHide, systemImage: "eye.slash", role: .destructive) { hide(row) }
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

/// The light theme's tones in both themes: the system's white titles don't read on the dark theme's pale ones.
private enum SwipeTint {
    static let hide = lightTone(of: .select.danger)
    static let mute = lightTone(of: .select.textSecondary)
    static let pin = lightTone(of: .select.accent)
    
    private static func lightTone(of color: Color) -> Color {
        Color(uiColor: UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: .light)))
    }
}

private extension View {
    func chatListRow() -> some View {
        listRowInsets(EdgeInsets())
            .listRowSeparator(.hidden)
            .listRowBackground(Color.select.bgScreen)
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
    /// What upstream finds: it searches by the name only.
    static let searchViewModel = viewModel(rooms: [dinners], searchQuery: "Ужин")
    static let emptyViewModel = emptyListViewModel()
    static let emptyCityViewModel = viewModel(rooms: [commonChat, otherChats[0]])
    static let noChatsInCityViewModel = viewModel(rooms: [commonChat])
    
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
        screen(emptyCityViewModel, cityID: "dubai")
            .previewDisplayName("Empty city")
        screen(noChatsInCityViewModel, cityID: "spb")
            .previewDisplayName("No chats in the city")
        screen(chatsViewModel, role: .admin)
            .previewLayout(.fixed(width: 402, height: 1037))
            .previewDisplayName("Admin")
    }
    
    static func screen(_ viewModel: HomeScreenViewModelType, cityID: String = "moscow", role: SelectPlatformRole? = nil) -> SelectHomeScreen {
        let runtime = SelectRuntime()
        if let role {
            let apiClient = SelectAPIClientMock(.existingUser)
            apiClient.groupsCityIDQueryCursorLimitReturnValue = .success(SelectGroupPage(groups: []))
            runtime.startSession(SelectSessionContext(userID: "@alice:select.test", apiClient: apiClient, role: .init(role)))
        }
        // The frame has both in the Moscow tab, and no type at the other groups: the catalogue doesn't have them.
        runtime.knownGroups = [commonChat.id: group(commonChat, kind: .open), otherChats[0].id: group(otherChats[0], kind: .closed)]
        return SelectHomeScreen(context: viewModel.context, runtime: runtime, listModel: makeListModel(),
                                cities: citiesModel(selectedCityID: cityID), contactsAccess: nil)
    }
    
    static func group(_ room: HomeScreenRoom, kind: SelectGroupKind) -> SelectGroupSummary {
        SelectGroupSummary(groupID: room.id, roomID: room.id, kind: kind, name: room.name, cityID: "moscow", memberCount: 128, myStatus: .joined)
    }
    
    static func citiesModel(selectedCityID: String) -> SelectCitiesModel {
        let cities = [SelectCity(id: "moscow", name: "Москва", groupCount: 12), SelectCity(id: "spb", name: "Петербург", groupCount: 7),
                      SelectCity(id: "london", name: "Лондон", groupCount: 5), SelectCity(id: "dubai", name: "Дубай", groupCount: 0)]
        let model = SelectCityPickerSheet_Previews.model(cities: cities, myCityIDs: cities.map(\.id))
        model.select(selectedCityID)
        return model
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
