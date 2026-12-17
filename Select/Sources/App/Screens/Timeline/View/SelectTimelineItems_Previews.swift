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
            item(text("Можно со мной ещё одного человека?", isOutgoing: true, status: .sending))
            item(text("Записываю всех, кто придёт, до 19:00.", isOutgoing: false), groupStyle: .first)
            item(text("Буду в 21:00", isOutgoing: false, reactions: [.init(accountOwnerID: "@alice:select.test", key: "👍", senders: [.init(id: "@alice:select.test", timestamp: .mock)])]), groupStyle: .last)
            item(.state(StateRoomTimelineItem(id: .randomEvent, body: "Ирина Белова вступила в группу", timestamp: .mock, isOutgoing: false,
                                              isEditable: false, canBeRepliedTo: false, sender: olga)))
        }
        .environment(\.timelineContext, viewModel.context)
        .background(Color.select.bgTimeline)
        .previewLayout(.fixed(width: 402, height: 1800))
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
        .previewLayout(.fixed(width: 402, height: 1200))
        .previewDisplayName("Fallback")
        
        item(.text(TextRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: true, isEditable: true, canBeRepliedTo: true,
                                        sender: .init(id: "@alice:select.test"), content: .init(body: "Пойду, запишите меня"),
                                        properties: .init(deliveryStatus: .sendingFailed(.unknown(reason: nil))))))
            .environment(\.timelineContext, viewModel.context)
            .background(Color.select.bgTimeline)
            .previewDisplayName("Not sent")
        
        VStack(spacing: 0) {
            item(reply(isOutgoing: false, to: .loaded(sender: olga, eventID: "$dinner", eventContent: .message(.text(.init(body: "Ужин сегодня в 21:00, ресторан в центре"))))))
            item(reply(isOutgoing: true, to: .loaded(sender: olga, eventID: "$photo", eventContent: .message(.image(photo)))))
            item(reply(isOutgoing: false, to: .loading(eventID: "$loading")))
        }
        .environment(\.timelineContext, viewModel.context)
        .background(Color.select.bgTimeline)
        .previewLayout(.fixed(width: 402, height: 1800))
        .previewDisplayName("Replies")
        
        VStack(spacing: 0) {
            item(album((0..<4).map { .mockImage(index: $0) }))
            item(album((0..<12).map { $0 == 1 ? .mockVideo(index: $0) : .mockImage(index: $0) }, caption: "Ужин в 21:00, центр"))
            item(album([.mockImage(index: 0), .mockFile(index: 1, filename: "Меню_ужин_март.pdf")]))
        }
        .environment(\.timelineContext, viewModel.context)
        .background(Color.select.bgTimeline)
        .previewLayout(.fixed(width: 402, height: 1800))
        .previewDisplayName("Albums")
        
        // The timeline table gets the names asynchronously, too late for a snapshot of the whole screen.
        TypingIndicatorView(typingMembers: TypingMembersObservableObject(members: ["Анна Смирнова"]))
            .background(Color.select.bgTimeline)
            .previewLayout(.sizeThatFits)
            .previewDisplayName("Typing")
    }
    
    static let photo = ImageRoomTimelineItemContent(filename: "photo.jpg", imageInfo: .mockImage, thumbnailInfo: .mockThumbnail, contentType: .jpeg)
    
    static func text(_ body: String, isOutgoing: Bool, reactions: [AggregatedReaction] = [], status: TimelineItemDeliveryStatus? = nil) -> RoomTimelineItemType {
        .text(TextRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: isOutgoing, isEditable: isOutgoing, canBeRepliedTo: true,
                                   sender: isOutgoing ? .init(id: "@alice:select.test") : olga, content: .init(body: body),
                                   properties: .init(reactions: reactions, deliveryStatus: status)))
    }
    
    static func reply(isOutgoing: Bool, to replyDetails: TimelineItemReplyDetails) -> RoomTimelineItemType {
        .text(TextRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: isOutgoing, isEditable: isOutgoing, canBeRepliedTo: true,
                                   sender: isOutgoing ? .init(id: "@alice:select.test") : olga, content: .init(body: "Буду в 21:00. Стол на шестерых можно?"),
                                   properties: .init(replyDetails: replyDetails)))
    }
    
    static func album(_ items: [GalleryItem], caption: String? = nil) -> RoomTimelineItemType {
        .gallery(GalleryRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: false, isEditable: false, canBeRepliedTo: true, sender: olga,
                                         content: .init(body: "", caption: caption, items: items)))
    }
    
    static func item(_ type: RoomTimelineItemType, groupStyle: TimelineGroupStyle = .single) -> some View {
        hook.view(for: RoomTimelineItemViewState(type: type, groupStyle: groupStyle), original: AnyView(EmptyView()))
    }
}
