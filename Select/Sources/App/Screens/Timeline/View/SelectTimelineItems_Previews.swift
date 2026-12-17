//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

// MARK: - Previews

/// The Select timeline items through the hook, as the timeline shows them; the fallback bubble covers
/// unsupported, poll and location items (AC-C3).
struct SelectTimelineItems_Previews: PreviewProvider, TestablePreview {
    static let viewModel = TimelineViewModel.mock
    static let hook = SelectTimelineItemViewHook(runtime: SelectRuntime())
    static let olga = TimelineItemSender(id: "@olga:select.test", displayName: "Ольга Соколова")
    
    static var previews: some View {
        VStack(spacing: 0) {
            item(.separator(.init(id: .virtual(uniqueID: .init("separator")), timestamp: .mock)))
            item(.text(TextRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: false, isEditable: false, canBeRepliedTo: true,
                                            sender: olga, content: .init(body: "Ужин сегодня в 21:00, центр. Есть 3 места."))))
            item(.text(TextRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: true, isEditable: true, canBeRepliedTo: true,
                                            sender: .init(id: "@alice:select.test"), content: .init(body: "Пойду, запишите меня"))))
            item(.state(StateRoomTimelineItem(id: .randomEvent, body: "Ирина Белова вступила в группу", timestamp: .mock, isOutgoing: false,
                                              isEditable: false, canBeRepliedTo: false, sender: olga)))
        }
        .environment(\.timelineContext, viewModel.context)
        .background(Color.select.bgTimeline)
        .previewDisplayName("Messages")
        
        VStack(spacing: 0) {
            item(.unsupported(UnsupportedRoomTimelineItem(id: .randomEvent, body: "", eventType: "m.custom", error: "",
                                                          timestamp: .mock, isOutgoing: false, isEditable: false, canBeRepliedTo: true, sender: olga)))
            item(.poll(PollRoomTimelineItem.mock(poll: .disclosed(createdByAccountOwner: false))))
            item(.location(LocationRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: true, isEditable: false, canBeRepliedTo: true,
                                                    sender: olga, content: .init(body: "Геолокация"))))
        }
        .environment(\.timelineContext, viewModel.context)
        .background(Color.select.bgTimeline)
        .previewDisplayName("Fallback")
        
        item(.text(TextRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: true, isEditable: true, canBeRepliedTo: true,
                                        sender: .init(id: "@alice:select.test"), content: .init(body: "Пойду, запишите меня"),
                                        properties: .init(deliveryStatus: .sendingFailed(.unknown(reason: nil))))))
            .environment(\.timelineContext, viewModel.context)
            .background(Color.select.bgTimeline)
            .previewDisplayName("Not sent")
        
        // The timeline table gets the names asynchronously, too late for a snapshot of the whole screen.
        TypingIndicatorView(typingMembers: TypingMembersObservableObject(members: ["Анна Смирнова"]))
            .background(Color.select.bgTimeline)
            .previewLayout(.sizeThatFits)
            .previewDisplayName("Typing")
    }
    
    static func item(_ type: RoomTimelineItemType) -> some View {
        hook.view(for: RoomTimelineItemViewState(type: type, groupStyle: .single), original: AnyView(EmptyView()))
    }
}
