//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import Foundation
import MatrixRustSDK
import MatrixRustSDKMocks

/// Rooms with a fixed timeline for the Select UI scenarios: the SDK timeline mock delivers the items once.
enum SelectTimelineFixtures {
    /// A direct chat with Анна: her message and the user's own, sent a minute ago (still editable).
    @MainActor
    static func directChat(id: String, ownUserID: String) -> JoinedRoomProxyMock {
        let anna = RoomMemberProxyMock(with: .init(userID: "@anna:select.test", displayName: "Анна Смирнова", membership: .join))
        let me = RoomMemberProxyMock(with: .init(userID: ownUserID, displayName: "Алиса", membership: .join))
        let room = JoinedRoomProxyMock(.init(id: id, name: "Анна Смирнова", isDirect: true, members: [anna, me], ownUserID: ownUserID))
        room.timeline = TimelineProxyMock(.init(timelineItemProvider: FixedTimelineItemProvider(items: [
            message("Привет! Ты в пятницу на ужине в центре?", sender: "@anna:select.test", isOwn: false),
            message("Да, буду в 19:30", sender: ownUserID, isOwn: true)
        ])))
        return room
    }
    
    static func message(_ body: String, sender: String, isOwn: Bool, sentAgo: TimeInterval = 60) -> EventTimelineItem {
        let content = TimelineItemContent.msgLike(content: .init(kind: .message(content: .init(msgType: .text(content: .init(body: body, formatted: nil)),
                                                                                               body: body,
                                                                                               isEdited: false,
                                                                                               mentions: nil)),
                                                                 inReplyTo: nil,
                                                                 threadRoot: nil,
                                                                 threadSummary: nil))
        let lazyProvider = LazyTimelineItemProviderSDKMock()
        lazyProvider.containsOnlyEmojisReturnValue = false
        lazyProvider.getShieldsStrictReturnValue = ShieldState.none
        lazyProvider.debugInfoReturnValue = .init(model: "", originalJson: nil, latestEditJson: nil)
        return EventTimelineItem(isRemote: true,
                                 eventOrTransactionId: .eventId(eventId: "$\(UUID().uuidString)"),
                                 sender: sender,
                                 senderProfile: .pending,
                                 forwarder: nil,
                                 forwarderProfile: nil,
                                 isOwn: isOwn,
                                 isEditable: isOwn,
                                 content: content,
                                 reactions: [],
                                 eventTypeRaw: nil,
                                 timestamp: UInt64(Date.now.addingTimeInterval(-sentAgo).timeIntervalSince1970 * 1000),
                                 localSendState: nil,
                                 editSendState: nil,
                                 redactionSendState: nil,
                                 redactionReason: nil,
                                 localCreatedAt: nil,
                                 readReceipts: [:],
                                 origin: nil,
                                 canBeRepliedTo: true,
                                 lazyProvider: lazyProvider)
    }
}

/// Appends fixed items to the timeline as soon as it's listened to.
private final class FixedTimelineItemProvider: TimelineItemProvider, @unchecked Sendable {
    init(items: [EventTimelineItem]) {
        let timeline = TimelineSDKMock()
        timeline.addListenerListenerClosure = { listener in
            let values = items.map { item in
                let timelineItem = TimelineItemSDKMock()
                timelineItem.asEventReturnValue = item
                timelineItem.uniqueIdReturnValue = .init(id: UUID().uuidString)
                return timelineItem
            }
            Task { await listener.onUpdate(diff: [.append(values: values)]) }
            return TaskHandleSDKMock()
        }
        super.init(timeline: timeline, kind: .live, paginationStatePublisher: Empty().eraseToAnyPublisher())
    }
}
