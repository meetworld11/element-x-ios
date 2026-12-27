//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import Foundation
import MatrixRustSDK
import MatrixRustSDKMocks
import Synchronization

/// A UI-test timeline that answers like a server: sent messages and replies appear, edits replace the text,
/// reactions toggle. It goes behind a `TimelineProxyMock`, the composer and the timeline stay upstream.
final class SelectScriptedTimeline: Sendable {
    private struct State {
        var listener: TimelineListener?
        var items: [(uniqueID: String, item: EventTimelineItem)] = []
        /// The text of the content built last: the edit that follows sends it.
        var lastBuiltMessage: String?
    }
    
    private let ownUserID: String
    private let state = Mutex(State())
    
    init(ownUserID: String, items: [EventTimelineItem]) {
        self.ownUserID = ownUserID
        state.withLock { $0.items = items.map { (UUID().uuidString, $0) } }
    }
    
    func install(on timeline: TimelineProxyMock) {
        let sdkTimeline = TimelineSDKMock()
        sdkTimeline.addListenerListenerClosure = { [self] listener in
            let values = state.withLock { state in
                state.listener = listener
                return state.items.map(Self.timelineItem)
            }
            listener.onUpdate(diff: [.append(values: values)])
            return TaskHandleSDKMock()
        }
        timeline.timelineItemProvider = TimelineItemProvider(timeline: sdkTimeline, kind: .live, paginationStatePublisher: Empty().eraseToAnyPublisher())
        
        timeline.sendMessageHtmlInReplyToEventIDIntentionalMentionsClosure = { [self] message, _, replyEventID, _ in
            let repliedItem = state.withLock { state in
                replyEventID.flatMap { eventID in state.items.first { $0.item.eventID == eventID }?.item }
            }
            append(SelectTimelineFixtures.message(message, sender: ownUserID, isOwn: true, inReplyTo: repliedItem, sentAgo: 0))
            return .success(())
        }
        timeline.buildMessageContentForHtmlIntentionalMentionsClosure = { [self] message, _, _ in
            state.withLock { $0.lastBuiltMessage = message }
            return RoomMessageEventContentWithoutRelationSDKMock()
        }
        timeline.editNewContentClosure = { [self] eventOrTransactionID, _ in
            let body = state.withLock { $0.lastBuiltMessage } ?? ""
            update(eventOrTransactionID) { item in
                item = SelectTimelineFixtures.message(body, eventID: item.eventID, sender: item.sender, isOwn: item.isOwn, isEdited: true, reactions: item.reactions)
            }
            return .success(())
        }
        timeline.toggleReactionToClosure = { [self] key, eventOrTransactionID in
            update(eventOrTransactionID) { item in
                if let index = item.reactions.firstIndex(where: { $0.key == key && $0.senders.contains { $0.senderId == ownUserID } }) {
                    item.reactions.remove(at: index)
                } else {
                    item.reactions.append(Reaction(key: key, senders: [.init(senderId: ownUserID, timestamp: 0, sendState: nil)]))
                }
            }
            return .success(())
        }
        timeline.messageEventContentForClosure = { _ in RoomMessageEventContentWithoutRelationSDKMock() }
    }
    
    private func append(_ item: EventTimelineItem) {
        let (listener, value) = state.withLock { state in
            let entry = (uniqueID: UUID().uuidString, item: item)
            state.items.append(entry)
            return (state.listener, Self.timelineItem(entry))
        }
        listener?.onUpdate(diff: [.pushBack(value: value)])
    }
    
    private func update(_ eventOrTransactionID: TimelineItemIdentifier.EventOrTransactionID, _ change: (inout EventTimelineItem) -> Void) {
        guard case .eventID(let eventID) = eventOrTransactionID else { return }
        let (listener, diff) = state.withLock { state -> (TimelineListener?, TimelineDiff?) in
            guard let index = state.items.firstIndex(where: { $0.item.eventID == eventID }) else { return (nil, nil) }
            change(&state.items[index].item)
            return (state.listener, .set(index: UInt32(index), value: Self.timelineItem(state.items[index])))
        }
        if let diff {
            listener?.onUpdate(diff: [diff])
        }
    }
    
    private static func timelineItem(_ entry: (uniqueID: String, item: EventTimelineItem)) -> TimelineItem {
        let timelineItem = TimelineItemSDKMock()
        timelineItem.asEventReturnValue = entry.item
        timelineItem.uniqueIdReturnValue = .init(id: entry.uniqueID)
        return timelineItem
    }
}

private extension EventTimelineItem {
    var eventID: String? {
        if case .eventId(let eventID) = eventOrTransactionId {
            eventID
        } else {
            nil
        }
    }
}
