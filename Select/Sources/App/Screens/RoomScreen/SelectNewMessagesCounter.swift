//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// Counts other people's messages that arrive while the user reads older ones: the number on the «down» button.
///
/// Upstream only knows that there are some, and only with a developer option that is off in release builds.
struct SelectNewMessagesCounter {
    private(set) var count = 0
    private var lastSeenID: TimelineItemIdentifier.UniqueID?
    
    mutating func update(with timelineState: TimelineState, isAtBottom: Bool) {
        // A timeline around an old message has its own item IDs.
        guard timelineState.isLive else {
            count = 0
            return
        }
        
        let items = timelineState.itemViewStates
        if isAtBottom {
            lastSeenID = items.last?.id
            count = 0
        } else if let index = items.lastIndex(where: { $0.id == lastSeenID }) {
            count = items[(index + 1)...].count { Self.isIncomingMessage($0.type) }
        } else {
            count = 0
        }
    }
    
    private static func isIncomingMessage(_ type: RoomTimelineItemType) -> Bool {
        switch type {
        case .text(let item as EventBasedTimelineItemProtocol),
             .notice(let item as EventBasedTimelineItemProtocol),
             .emote(let item as EventBasedTimelineItemProtocol),
             .image(let item as EventBasedTimelineItemProtocol),
             .video(let item as EventBasedTimelineItemProtocol),
             .audio(let item as EventBasedTimelineItemProtocol),
             .file(let item as EventBasedTimelineItemProtocol),
             .gallery(let item as EventBasedTimelineItemProtocol),
             .voice(let item as EventBasedTimelineItemProtocol),
             .sticker(let item as EventBasedTimelineItemProtocol),
             .location(let item as EventBasedTimelineItemProtocol),
             .liveLocation(let item as EventBasedTimelineItemProtocol),
             .poll(let item as EventBasedTimelineItemProtocol),
             .encrypted(let item as EventBasedTimelineItemProtocol),
             .unsupported(let item as EventBasedTimelineItemProtocol):
            !item.isOutgoing
        default:
            false
        }
    }
}
