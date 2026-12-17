//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Testing

struct SelectNewMessagesCounterTests {
    private let seen = [Self.makeText(isOutgoing: false)]
    private let arrived: [RoomTimelineItemProtocol] = [Self.makeText(isOutgoing: false),
                                                       Self.makeText(isOutgoing: true),
                                                       StateRoomTimelineItem(id: .randomEvent, body: "", timestamp: .mock, isOutgoing: false,
                                                                             isEditable: false, canBeRepliedTo: false, sender: .test),
                                                       Self.makeText(isOutgoing: false)]
    
    @Test("Other people's messages count while the user reads older ones, until they are back at the bottom")
    func scrolledUp() {
        var counter = SelectNewMessagesCounter()
        counter.update(with: makeState(seen), isAtBottom: true)
        counter.update(with: makeState(seen), isAtBottom: false)
        #expect(counter.count == 0)
        
        counter.update(with: makeState(seen + arrived), isAtBottom: false)
        #expect(counter.count == 2)
        
        counter.update(with: makeState(seen + arrived), isAtBottom: true)
        #expect(counter.count == 0)
        
        counter.update(with: makeState(seen + arrived), isAtBottom: false)
        #expect(counter.count == 0)
    }
    
    @Test("A timeline around an old message shows no count, and the live one gets its count back")
    func detachedTimeline() {
        var counter = SelectNewMessagesCounter()
        counter.update(with: makeState(seen), isAtBottom: true)
        
        counter.update(with: makeState(seen + arrived, isLive: false), isAtBottom: false)
        #expect(counter.count == 0)
        
        counter.update(with: makeState(seen + arrived), isAtBottom: false)
        #expect(counter.count == 2)
    }
    
    private func makeState(_ items: [RoomTimelineItemProtocol], isLive: Bool = true) -> TimelineState {
        var state = TimelineState()
        state.isLive = isLive
        for item in items {
            state.itemsDictionary[item.id.uniqueID] = RoomTimelineItemViewState(item: item, groupStyle: .single)
        }
        return state
    }
    
    private static func makeText(isOutgoing: Bool) -> RoomTimelineItemProtocol {
        TextRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: isOutgoing, isEditable: false, canBeRepliedTo: true,
                             sender: .test, content: .init(body: "Привет"))
    }
}
