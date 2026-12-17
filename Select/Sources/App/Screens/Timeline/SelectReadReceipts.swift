//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// Who has read the user's own messages.
enum SelectReadReceipts {
    /// Everyone who has read the message. Matrix keeps a person's receipt only on the newest message they read, so the receipts
    /// of the later messages count too, and so do the people who wrote those.
    static func readers(of item: EventBasedTimelineItemProtocol, in items: [RoomTimelineItemViewState]) -> [ReadReceipt] {
        guard let index = items.firstIndex(where: { $0.id == item.id.uniqueID }) else { return item.properties.orderedReadReceipts }
        var userIDs: Set<String> = []
        return items[index...].compactMap(\.type.message).flatMap { message in
            message.properties.orderedReadReceipts + (message.isOutgoing ? [] : [ReadReceipt(userID: message.sender.id, formattedTimestamp: nil)])
        }
        .filter { userIDs.insert($0.userID).inserted }
    }
    
    /// «Прочитали» is only under the last of the user's own messages (Figma 1:6316).
    static func isLastOwnMessage(_ item: EventBasedTimelineItemProtocol, in items: [RoomTimelineItemViewState]) -> Bool {
        items.last { $0.type.message?.isOutgoing == true }?.id == item.id.uniqueID
    }
}

private extension RoomTimelineItemType {
    /// The item when someone sent it as a message: no state events, calls or separators.
    var message: EventBasedTimelineItemProtocol? {
        switch self {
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
             .poll(let item as EventBasedTimelineItemProtocol),
             .location(let item as EventBasedTimelineItemProtocol),
             .liveLocation(let item as EventBasedTimelineItemProtocol),
             .encrypted(let item as EventBasedTimelineItemProtocol),
             .redacted(let item as EventBasedTimelineItemProtocol),
             .unsupported(let item as EventBasedTimelineItemProtocol):
            item
        default:
            nil
        }
    }
}
