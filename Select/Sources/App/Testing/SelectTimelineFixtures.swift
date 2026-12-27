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
    static func directChat(id: String, ownUserID: String, name: String = "Анна Смирнова") -> JoinedRoomProxyMock {
        let anna = RoomMemberProxyMock(with: .init(userID: "@anna:select.test", displayName: name, membership: .join))
        let me = RoomMemberProxyMock(with: .init(userID: ownUserID, displayName: "Алиса", membership: .join))
        let room = JoinedRoomProxyMock(.init(id: id, name: name, isDirect: true, members: [anna, me], ownUserID: ownUserID))
        let timeline = TimelineProxyMock(.init())
        SelectScriptedTimeline(ownUserID: ownUserID, items: [
            message("Привет! Ты в пятницу на ужине в центре?", sender: "@anna:select.test", senderName: name, isOwn: false),
            message("Да, буду в 19:30", sender: ownUserID, senderName: "Алиса", isOwn: true)
        ]).install(on: timeline)
        room.timeline = timeline
        return room
    }
    
    /// A group where Ольга is the admin (power level 100) and Мария a member, each with a message.
    static func group(id: String, ownUserID: String, ownPowerLevel: Int = 0) -> JoinedRoomProxyMock {
        let olga = RoomMemberProxyMock(with: .init(userID: olgaID, displayName: "Ольга Соколова", membership: .join, powerLevel: .init(value: 100)))
        let maria = RoomMemberProxyMock(with: .init(userID: "@maria:select.test", displayName: "Мария", membership: .join))
        let me = RoomMemberProxyMock(with: .init(userID: ownUserID, displayName: "Алиса", membership: .join, powerLevel: .init(value: ownPowerLevel)))
        let bot = RoomMemberProxyMock(with: .init(userID: SelectBot.userID(onServerOf: ownUserID), displayName: "Модерация Select", membership: .join,
                                                  powerLevel: .init(value: 100)))
        let room = JoinedRoomProxyMock(.init(id: id, name: "Ужин в центре", isDirect: false, members: [olga, maria, me, bot], ownUserID: ownUserID))
        (room.infoPublisher.value.powerLevels as? RoomPowerLevelsProxyMock)?.userPowerLevels = [olgaID: 100]
        room.timeline = TimelineProxyMock(.init(timelineItemProvider: FixedTimelineItemProvider(items: [
            message("Кто будет в пятницу?", sender: "@maria:select.test", senderName: "Мария", isOwn: false),
            message("Сбор в 19:00 у входа", sender: olgaID, senderName: "Ольга Соколова", isOwn: false)
        ])))
        return room
    }
    
    static let olgaID = "@olga:select.test"
    
    /// An invite to a direct chat from Анна, a stranger.
    static func directChatInvite(id: String) -> InvitedRoomProxyMock {
        let anna = RoomMemberProxyMock(with: .init(userID: "@anna:select.test", displayName: "Анна Смирнова", membership: .join))
        let room = InvitedRoomProxyMock(.init(id: id, name: "Анна Смирнова", members: [anna], inviter: anna))
        (room.info as? RoomInfoProxyMock)?.isDirect = true
        return room
    }
    
    static func message(_ body: String,
                        eventID: String? = nil,
                        sender: String,
                        senderName: String? = nil,
                        isOwn: Bool,
                        isEdited: Bool = false,
                        reactions: [Reaction] = [],
                        inReplyTo: EventTimelineItem? = nil,
                        sentAgo: TimeInterval = 60) -> EventTimelineItem {
        let content = TimelineItemContent.msgLike(content: .init(kind: .message(content: .init(msgType: .text(content: .init(body: body, formatted: nil)),
                                                                                               body: body,
                                                                                               isEdited: isEdited,
                                                                                               mentions: nil)),
                                                                 inReplyTo: inReplyTo.map(FixedReplyDetails.init),
                                                                 threadRoot: nil,
                                                                 threadSummary: nil))
        let lazyProvider = LazyTimelineItemProviderSDKMock()
        lazyProvider.containsOnlyEmojisReturnValue = false
        lazyProvider.getShieldsStrictReturnValue = ShieldState.none
        lazyProvider.debugInfoReturnValue = .init(model: "", originalJson: nil, latestEditJson: nil)
        return EventTimelineItem(isRemote: true,
                                 eventOrTransactionId: .eventId(eventId: eventID ?? "$\(UUID().uuidString)"),
                                 sender: sender,
                                 senderProfile: senderName.map { .ready(displayName: $0, displayNameAmbiguous: false, avatarUrl: nil, status: nil, call: nil) } ?? .pending,
                                 forwarder: nil,
                                 forwarderProfile: nil,
                                 isOwn: isOwn,
                                 isEditable: isOwn,
                                 content: content,
                                 reactions: reactions,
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

/// The quote of a message that is already loaded.
private final nonisolated class FixedReplyDetails: InReplyToDetails, @unchecked Sendable {
    private let item: EventTimelineItem
    
    init(item: EventTimelineItem) {
        self.item = item
        super.init(noHandle: .init())
    }
    
    @available(*, unavailable)
    required init(unsafeFromHandle handle: UInt64) {
        fatalError("init(unsafeFromHandle:) has not been implemented")
    }
    
    override func event() -> EmbeddedEventDetails {
        .ready(content: item.content, sender: item.sender, senderProfile: item.senderProfile, timestamp: item.timestamp, eventOrTransactionId: item.eventOrTransactionId)
    }
    
    override func eventId() -> String {
        if case .eventId(let eventID) = item.eventOrTransactionId {
            eventID
        } else {
            ""
        }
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
