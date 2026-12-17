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
        
        SelectHomeScreen.setSearchQuery("Ужин", in: viewModel.context)
        #expect(viewModel.context.isSearchFieldFocused)
        try await waitForFilter(of: provider) { filter in
            if case .search(let query) = filter {
                query == "Ужин"
            } else {
                false
            }
        }
        
        SelectHomeScreen.setSearchQuery("", in: viewModel.context)
        #expect(!viewModel.context.isSearchFieldFocused)
        try await waitForFilter(of: provider) { filter in
            if case .all = filter {
                true
            } else {
                false
            }
        }
    }
    
    // MARK: - Helpers
    
    private func waitForFilter(of provider: RoomSummaryProviderMock, where matches: (RoomSummaryProviderFilter) -> Bool) async throws {
        for _ in 0..<100 {
            if let filter = provider.setFilterReceivedFilter, matches(filter) {
                return
            }
            try await Task.sleep(for: .milliseconds(20))
        }
        Issue.record("The room list filter didn't change as expected: \(String(describing: provider.setFilterReceivedFilter))")
    }
    
    private static let userDefaults = UserDefaults(suiteName: "select.chat.list.tests") ?? .standard
    
    private mutating func setupModel() {
        Self.userDefaults.removePersistentDomain(forName: "select.chat.list.tests")
        notificationSettings = NotificationSettingsProxyMock(with: .init())
        model = SelectChatListModel(userID: "@alice:select.test", userDefaults: Self.userDefaults, notificationSettings: notificationSettings)
    }
    
    private func makeRoom(_ id: String, isFavourite: Bool = false, lastMessage: String = "Сообщение") -> HomeScreenRoom {
        HomeScreenRoom(id: id, roomID: id, type: .room,
                       badges: .init(isDotShown: false, notificationCount: 0, isMentionShown: false, isMuteShown: false, callBadgeType: .none),
                       name: id, isDirect: false, isHighlighted: false, isFavourite: isFavourite, timestamp: "12:00",
                       lastMessage: AttributedString(lastMessage), lastMessageState: nil,
                       avatar: .room(id: id, name: id, avatarURL: nil), statusEmoji: nil, canonicalAlias: nil, isTombstoned: false)
    }
}
