//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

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
    
    // MARK: - Helpers
    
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
