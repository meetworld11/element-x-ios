//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Foundation
import Testing

struct SelectMessageMenuTests {
    static let now = Date(timeIntervalSince1970: 1_800_000_000)
    
    @Test("A direct chat's own text message offers exactly reply, copy, forward, edit")
    func dmOwnText() {
        let actions = menu(for: textItem(isOutgoing: true), isDM: true)
        
        #expect(Set(actions) == [.reply(isThread: false), .copy, .forward(itemID: itemID), .edit])
    }
    
    @Test("A direct chat's incoming text message offers exactly reply, copy, forward, report")
    func dmIncomingText() {
        let actions = menu(for: textItem(isOutgoing: false), isDM: true)
        
        #expect(Set(actions) == [.reply(isThread: false), .copy, .forward(itemID: itemID), .report])
    }
    
    @Test("No pinning, links, translation, source, caption removal or deleting in a direct chat")
    func dmRemoved() {
        let actions = menu(for: textItem(isOutgoing: true), isDM: true) + menu(for: textItem(isOutgoing: false), isDM: true)
        
        for action in actions {
            switch action {
            case .pin, .unpin, .copyPermalink, .translate, .removeCaption, .viewSource, .redact:
                Issue.record("\(action) must not be in a direct chat's menu")
            default:
                break
            }
        }
    }
    
    @Test("A group keeps the upstream menu without links to messages and translation")
    func group() {
        let item = textItem(isOutgoing: true)
        let upstream = provider(for: item, isDM: false).makeActions()
        
        #expect(SelectMessageMenu.actions(from: upstream, for: item, isDM: false, now: Self.now)
            == ((upstream?.actions ?? []) + (upstream?.secondaryActions ?? [])).filter { $0 != .copyPermalink && $0 != .translate })
    }
    
    @Test("The menu's order: reply, copy, forward, «Написать лично» to someone else in a group, edit, and the complaint last")
    func order() {
        func items(isOutgoing: Bool, isDM: Bool) -> [SelectMessageMenu.Item] {
            let item = textItem(isOutgoing: isOutgoing)
            return SelectMessageMenu.items(from: provider(for: item, isDM: isDM).makeActions(), for: item, isDM: isDM, now: Self.now)
        }
        let first: [SelectMessageMenu.Item] = [.upstream(.reply(isThread: false)), .upstream(.copy), .upstream(.forward(itemID: itemID))]
        
        #expect(items(isOutgoing: false, isDM: true) == first + [.upstream(.report)])
        #expect(items(isOutgoing: true, isDM: true) == first + [.upstream(.edit)])
        
        let incoming = items(isOutgoing: false, isDM: false)
        #expect(Array(incoming.prefix(4)) == first + [.writePrivately])
        #expect(incoming.last == .upstream(.report))
        #expect(!incoming.contains(.upstream(.copyPermalink)) && !incoming.contains(.upstream(.translate)))
        #expect(!items(isOutgoing: true, isDM: false).contains(.writePrivately))
    }
    
    @Test("The quick reactions fit the menu's row, and the thumb is the same emoji as upstream's")
    func quickReactions() {
        let upstream = provider(for: textItem(isOutgoing: false), isDM: false).makeActions()
        
        #expect(SelectMessageMenu.quickReactions.count == 4)
        #expect(SelectMessageMenu.quickReactions.first == upstream?.reactions.first?.key)
    }
    
    @Test("Without the upstream menu there is nothing to show")
    func noMenu() {
        #expect(SelectMessageMenu.items(from: nil, for: textItem(isOutgoing: false), isDM: false, now: Self.now).isEmpty)
    }
    
    @Test("Editing ends 15 minutes after sending, in direct chats and groups", arguments: [true, false])
    func editWindow(isDM: Bool) {
        let fresh = textItem(isOutgoing: true, sentAgo: 14 * 60)
        let old = textItem(isOutgoing: true, sentAgo: 16 * 60)
        
        #expect(menu(for: fresh, isDM: isDM).contains(.edit))
        #expect(!menu(for: old, isDM: isDM).contains(.edit))
    }
    
    @Test("The timeline hook keeps the power levels and turns off deleting and pinning in a direct chat only")
    func timelineScreenHook() {
        let runtime = SelectRuntime()
        let hook = SelectTimelineScreenHook(runtime: runtime)
        var state = TimelineViewModel.mock.context.viewState
        state.canCurrentUserRedactSelf = true
        state.canCurrentUserRedactOthers = true
        state.canCurrentUserPin = true
        let room = JoinedRoomProxyMock(.init(id: "!group"))
        (room.infoPublisher.value.powerLevels as? RoomPowerLevelsProxyMock)?.userPowerLevels = ["@olga:select.test": 100]
        #expect(runtime.roomPowerLevels.isEmpty)
        
        #expect(hook.update(state, roomInfo: room.infoPublisher.value).canCurrentUserRedactSelf)
        #expect(runtime.roomPowerLevels["!group"] == ["@olga:select.test": 100])
        
        state.isDM = true
        let dmState = hook.update(state, roomInfo: room.infoPublisher.value)
        #expect(!dmState.canCurrentUserRedactSelf)
        #expect(!dmState.canCurrentUserRedactOthers)
        #expect(!dmState.canCurrentUserPin)
    }
    
    // MARK: - Helpers
    
    private let itemID = TimelineItemIdentifier.event(uniqueID: .init("item"), eventOrTransactionID: .eventID("$item"))
    
    private func menu(for item: TextRoomTimelineItem, isDM: Bool) -> [TimelineItemMenuAction] {
        SelectMessageMenu.actions(from: provider(for: item, isDM: isDM).makeActions(), for: item, isDM: isDM, now: Self.now)
    }
    
    /// The upstream provider with the state the Select timeline hook leaves: a direct chat can't delete or pin.
    private func provider(for item: TextRoomTimelineItem, isDM: Bool) -> TimelineItemMenuActionProvider {
        TimelineItemMenuActionProvider(timelineItem: item,
                                       canCurrentUserSendMessage: true,
                                       canCurrentUserRedactSelf: !isDM,
                                       canCurrentUserRedactOthers: !isDM,
                                       canCurrentUserPin: !isDM,
                                       pinnedEventIDs: [],
                                       isViewSourceEnabled: true,
                                       areThreadsEnabled: false,
                                       timelineKind: .live,
                                       emojiProvider: EmojiProvider(userSettings: .mock()))
    }
    
    private func textItem(isOutgoing: Bool, sentAgo: TimeInterval = 60) -> TextRoomTimelineItem {
        TextRoomTimelineItem(id: itemID,
                             timestamp: Self.now.addingTimeInterval(-sentAgo),
                             isOutgoing: isOutgoing,
                             isEditable: isOutgoing,
                             canBeRepliedTo: true,
                             sender: .init(id: isOutgoing ? "@alice:select.test" : "@bob:select.test"),
                             content: .init(body: "Привет"))
    }
}
