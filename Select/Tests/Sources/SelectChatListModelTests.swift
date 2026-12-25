//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
@testable import ElementX
import Foundation
import Testing

struct SelectChatListModelTests {
    private var notificationSettings: NotificationSettingsProxyMock!
    private var model: SelectChatListModel!
    
    @Test("Pinned chats come first; pinning shows before the room list catches up")
    mutating func pin() {
        setupModel()
        let rooms = [makeRoom("a"), makeRoom("b", isFavourite: true), makeRoom("c")]
        #expect(model.sections(of: rooms).pinned.map(\.id) == ["b"])
        
        model.setPinned(true, roomID: "c")
        model.setPinned(false, roomID: "b")
        
        let sections = model.sections(of: rooms)
        #expect(sections.pinned.map(\.id) == ["c"])
        #expect(sections.others.map(\.id) == ["a", "b"])
    }
    
    @Test("A hidden chat stays hidden until a new message, also after a restart")
    mutating func hide() {
        setupModel()
        let room = makeRoom("a", lastMessage: "Привет")
        model.hide(room)
        #expect(model.sections(of: [room]).others.isEmpty)
        
        let restarted = SelectChatListModel(userID: "@alice:select.test", userDefaults: Self.userDefaults, notificationSettings: nil)
        #expect(restarted.sections(of: [room]).others.isEmpty)
        #expect(restarted.sections(of: [makeRoom("a", lastMessage: "Новое")]).others.map(\.id) == ["a"])
    }
    
    @Test("Muting sets the room's mode; a failure puts the bell back")
    mutating func mute() async {
        setupModel()
        let room = makeRoom("a")
        
        await model.setMuted(true, roomID: "a")
        #expect(notificationSettings.setNotificationModeRoomIdModeReceivedArguments?.mode == .mute)
        #expect(model.sections(of: [room]).others.first?.isMuted == true)
        
        notificationSettings.restoreDefaultNotificationModeRoomIdThrowableError = ClientProxyMockError.generic
        await model.setMuted(false, roomID: "a")
        #expect(model.sections(of: [room]).others.first?.isMuted == true)
    }
    
    @Test("Once the room list shows a swipe's change, later changes made elsewhere show too")
    mutating func confirmedChanges() async {
        setupModel()
        model.setPinned(true, roomID: "a")
        await model.setMuted(true, roomID: "a")
        
        // The list hasn't caught up: the swipe still shows.
        model.dropConfirmedOverrides(for: [makeRoom("a")])
        #expect(model.sections(of: [makeRoom("a")]).pinned.map(\.isMuted) == [true])
        
        model.dropConfirmedOverrides(for: [makeRoom("a", isFavourite: true, isMuted: true)])
        #expect(model.sections(of: [makeRoom("a")]).others.map(\.isMuted) == [false])
    }
    
    @Test("A failed swipe goes back to the room list's bell when the list showed the previous swipe before it was answered")
    mutating func bellConfirmedBeforeAnswer() async throws {
        setupModel()
        let model = try #require(model)
        let mutedRoom = makeRoom("a", isMuted: true)
        notificationSettings.setNotificationModeRoomIdModeClosure = { _, _ in
            model.dropConfirmedOverrides(for: [mutedRoom])
        }
        await model.setMuted(true, roomID: "a")
        
        // The sound is turned on elsewhere, and the next swipe fails.
        notificationSettings.setNotificationModeRoomIdModeClosure = nil
        notificationSettings.setNotificationModeRoomIdModeThrowableError = ClientProxyMockError.generic
        await model.setMuted(true, roomID: "a")
        
        #expect(model.sections(of: [makeRoom("a")]).others.map(\.isMuted) == [false])
    }
    
    @Test("A pin the room list never confirms goes back")
    mutating func unconfirmedPin() async throws {
        setupModel(pinTimeout: .milliseconds(50))
        model.setPinned(true, roomID: "a")
        #expect(model.sections(of: [makeRoom("a")]).pinned.map(\.id) == ["a"])
        
        try await deferFulfillment(model.observe(\.pinnedOverrides)) { $0.isEmpty }.fulfill()
        #expect(model.sections(of: [makeRoom("a")]).others.map(\.id) == ["a"])
    }
    
    @Test("A search lists every match together: no pinned section, hidden chats included")
    mutating func search() {
        setupModel()
        let rooms = [makeRoom("a", isFavourite: true), makeRoom("b")]
        model.hide(rooms[1])
        #expect(model.sections(of: rooms).others.isEmpty)
        
        let sections = model.sections(of: rooms, isSearching: true)
        #expect(sections.pinned.isEmpty)
        #expect(sections.others.map(\.id) == ["a", "b"])
        #expect(sections.others.first?.isPinned == true)
    }
    
    @Test("The visible range follows the upstream indices, whatever the sections and hidden rows")
    func visibleRange() {
        let rooms = (0..<6).map { makeRoom("r\($0)") }
        var visible = SelectVisibleRows()
        #expect(visible.range(in: rooms) == nil)
        
        // A pinned row far down the list shows first, then a row near the top.
        visible.appeared("r4")
        visible.appeared("r1")
        #expect(visible.range(in: rooms) == 1..<5)
        
        visible.disappeared("r4")
        #expect(visible.range(in: rooms) == 1..<2)
        #expect(visible.range(in: Array(rooms.dropFirst(3))) == nil)
    }
    
    @Test("A city leaves its groups, every direct chat and the groups whose city isn't known; a search finds all of them")
    mutating func cityFilter() {
        setupModel()
        let rooms = [makeRoom("moscow"), makeRoom("dubai", isFavourite: true), makeRoom("anna", isDirect: true), makeRoom("unknown")]
        let groups = ["moscow": makeGroup("moscow", cityID: "moscow", kind: .closed), "dubai": makeGroup("dubai", cityID: "dubai")]
        
        let allCities = model.sections(of: rooms, groups: groups)
        #expect(allCities.pinned.map(\.id) == ["dubai"])
        #expect(allCities.others.map(\.id) == ["moscow", "anna", "unknown"])
        #expect(allCities.pinned.map(\.groupType) == [.open])
        #expect(allCities.others.map(\.groupType) == [.closed, nil, nil])
        
        let moscow = model.sections(of: rooms, cityID: "moscow", groups: groups)
        #expect(moscow.pinned.isEmpty)
        #expect(moscow.others.map(\.id) == ["moscow", "anna", "unknown"])
        #expect(model.sections(of: rooms, cityID: "london", groups: groups).others.map(\.id) == ["anna", "unknown"])
        #expect(model.sections(of: rooms, isSearching: true, cityID: "moscow", groups: groups).others.map(\.id) == ["moscow", "dubai", "anna", "unknown"])
    }
    
    @Test("The whole catalogue loads when the chats open, then once for every new group that isn't in it")
    mutating func loadGroups() async {
        setupModel()
        let apiClient = SelectAPIClientMock(.existingUser)
        let firstPage = SelectGroupPage(groups: [makeGroup("a", cityID: "moscow")], nextCursor: "2")
        let secondPage = SelectGroupPage(groups: [makeGroup("b", cityID: "dubai")])
        apiClient.groupsCityIDQueryCursorLimitClosure = { _, _, cursor, _ in .success(cursor == nil ? firstPage : secondPage) }
        let runtime = makeRuntime(apiClient: apiClient)
        let rooms = [makeRoom("a"), makeRoom("b"), makeRoom("anna", isDirect: true)]
        
        await model.loadGroups(for: rooms, runtime: runtime, isAppearing: true)
        #expect(runtime.knownGroups.mapValues(\.cityID) == ["a": "moscow", "b": "dubai"])
        #expect(apiClient.groupsCityIDQueryCursorLimitCallsCount == 2)
        
        // Everything is known: neither a change of the list nor coming back asks again.
        await model.loadGroups(for: rooms, runtime: runtime)
        await model.loadGroups(for: rooms, runtime: runtime, isAppearing: true)
        #expect(apiClient.groupsCityIDQueryCursorLimitCallsCount == 2)
        
        await model.loadGroups(for: rooms + [makeRoom("new")], runtime: runtime)
        #expect(apiClient.groupsCityIDQueryCursorLimitCallsCount == 4)
        await model.loadGroups(for: rooms + [makeRoom("new")], runtime: runtime)
        #expect(apiClient.groupsCityIDQueryCursorLimitCallsCount == 4)
    }
    
    @Test("A failed catalogue is asked again when the chats come back, not at every change of the list")
    mutating func loadGroupsFailure() async {
        setupModel()
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.groupsCityIDQueryCursorLimitReturnValue = .failure(.network)
        let runtime = makeRuntime(apiClient: apiClient)
        let rooms = [makeRoom("a")]
        
        await model.loadGroups(for: rooms, runtime: runtime, isAppearing: true)
        await model.loadGroups(for: rooms, runtime: runtime)
        #expect(apiClient.groupsCityIDQueryCursorLimitCallsCount == 1)
        #expect(runtime.knownGroups.isEmpty)
        
        // The same page with a cursor again and again doesn't keep it loading.
        apiClient.groupsCityIDQueryCursorLimitReturnValue = .success(SelectGroupPage(groups: [makeGroup("a", cityID: "moscow")], nextCursor: "2"))
        await model.loadGroups(for: rooms, runtime: runtime, isAppearing: true)
        #expect(runtime.knownGroups["a"]?.cityID == "moscow")
        #expect(apiClient.groupsCityIDQueryCursorLimitCallsCount == 3)
    }
    
    @Test("With a city chosen the range reaches the end of the upstream list, so its next pages load")
    func visibleRangeInCity() {
        let rooms = (0..<6).map { makeRoom("r\($0)") }
        var visible = SelectVisibleRows()
        #expect(visible.range(in: rooms, isFilteredByCity: true) == 0..<6)
        #expect(visible.range(in: [], isFilteredByCity: true) == nil)
        
        visible.appeared("r2")
        #expect(visible.range(in: rooms) == 2..<3)
        #expect(visible.range(in: rooms, isFilteredByCity: true) == 2..<6)
    }
    
    @Test("A query focuses the upstream search so it filters; clearing it brings the full list back")
    func searchFocusAndFilter() async throws {
        let provider = RoomSummaryProviderMock(.init(state: .loaded([])))
        let clientProxy = ClientProxyMock(.init(userID: "@alice:select.test", roomSummaryProvider: provider))
        let userSession = UserSessionMock(.init(clientProxy: clientProxy))
        let viewModel = HomeScreenViewModel(userSession: userSession,
                                            availableSessionsPublisher: .init([.init(userSession: userSession)]),
                                            selectedRoomPublisher: CurrentValueSubject<String?, Never>(nil).asCurrentValuePublisher(),
                                            analyticsService: AnalyticsServiceMock(.init()),
                                            bugReportService: BugReportServiceMock(.init()),
                                            userIndicatorController: UserIndicatorControllerMock())
        
        let filters = PassthroughSubject<RoomSummaryProviderFilter, Never>()
        let setFilter = provider.setFilterClosure
        provider.setFilterClosure = { filter in
            setFilter?(filter)
            filters.send(filter)
        }
        
        let searching = deferFulfillment(filters) { $0 == .search(query: "Ужин") }
        SelectHomeScreen.setSearchQuery("Ужин", in: viewModel.context)
        #expect(viewModel.context.isSearchFieldFocused)
        try await searching.fulfill()
        
        let cleared = deferFulfillment(filters) { $0 == .all(filters: []) }
        SelectHomeScreen.setSearchQuery("", in: viewModel.context)
        #expect(!viewModel.context.isSearchFieldFocused)
        try await cleared.fulfill()
    }
    
    @Test("The query is marked in the chat's name whatever its case", arguments: [("Ужины в центре", "ужин", "Ужин"), ("Москва — общий чат", "ЧАТ", "чат"), ("Анна Смирнова", "ужин", nil)] as [(String, String, String?)])
    func highlightedMatch(name: String, query: String, match: String?) {
        #expect(SelectHighlightedText.match(of: query, in: name).map { String(name[$0]) } == match)
    }
    
    // MARK: - Helpers
    
    private static let userDefaults = UserDefaults(suiteName: "select.chat.list.tests") ?? .standard
    
    private mutating func setupModel(pinTimeout: Duration = .seconds(30)) {
        Self.userDefaults.removePersistentDomain(forName: "select.chat.list.tests")
        notificationSettings = NotificationSettingsProxyMock(with: .init())
        model = SelectChatListModel(userID: "@alice:select.test", userDefaults: Self.userDefaults, notificationSettings: notificationSettings,
                                    pinTimeout: pinTimeout)
    }
    
    private func makeRuntime(apiClient: SelectAPIClientMock) -> SelectRuntime {
        let runtime = SelectRuntime()
        runtime.startSession(SelectSessionContext(userID: "@alice:select.test", apiClient: apiClient))
        return runtime
    }
    
    private func makeGroup(_ roomID: String, cityID: String, kind: SelectGroupKind = .open) -> SelectGroupSummary {
        SelectGroupSummary(groupID: roomID, roomID: roomID, kind: kind, name: roomID, cityID: cityID, memberCount: 1, myStatus: .joined)
    }
    
    private func makeRoom(_ id: String, isDirect: Bool = false, isFavourite: Bool = false, isMuted: Bool = false, lastMessage: String = "Сообщение") -> HomeScreenRoom {
        HomeScreenRoom(id: id, roomID: id, type: .room,
                       badges: .init(isDotShown: false, notificationCount: 0, isMentionShown: false, isMuteShown: isMuted, callBadgeType: .none),
                       name: id, isDirect: isDirect, isHighlighted: false, isFavourite: isFavourite, timestamp: "12:00",
                       lastMessage: AttributedString(lastMessage), lastMessageState: nil,
                       avatar: .room(id: id, name: id, avatarURL: nil), statusEmoji: nil, canonicalAlias: nil, isTombstoned: false)
    }
}
