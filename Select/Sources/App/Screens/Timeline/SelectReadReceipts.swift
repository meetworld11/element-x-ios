//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import Foundation

/// Who has read the user's own messages, counted for the whole timeline at once.
struct SelectReadReceipts {
    private var readers: [TimelineItemIdentifier.UniqueID: [ReadReceipt]] = [:]
    private var lastOwnMessageID: TimelineItemIdentifier.UniqueID?
    
    init(in items: [RoomTimelineItemViewState]) {
        // From the newest message to the oldest: whoever read a later message read this one too.
        var laterReaders: [ReadReceipt] = []
        for item in items.reversed() {
            guard let message = item.type.message else { continue }
            var userIDs: Set<String> = []
            let messageReaders = message.properties.orderedReadReceipts + (message.isOutgoing ? [] : [ReadReceipt(userID: message.sender.id, formattedTimestamp: nil)])
            if !messageReaders.isEmpty {
                laterReaders = (messageReaders + laterReaders).filter { userIDs.insert($0.userID).inserted }
            }
            if message.isOutgoing {
                readers[item.id] = laterReaders
                lastOwnMessageID = lastOwnMessageID ?? item.id
            }
        }
    }
    
    /// Everyone who has read the user's own message. Matrix keeps a person's receipt only on the newest message they read, so
    /// the receipts of the later messages count too, and so do the people who wrote those.
    func readers(of item: EventBasedTimelineItemProtocol) -> [ReadReceipt] {
        readers[item.id.uniqueID] ?? item.properties.orderedReadReceipts
    }
    
    /// «Прочитали» is only under the last of the user's own messages (Figma 1:6316).
    func isLastOwnMessage(_ item: EventBasedTimelineItemProtocol) -> Bool {
        lastOwnMessageID == item.id.uniqueID
    }
}

/// Keeps the receipts of a timeline until it changes: every own message on the screen asks for them.
final class SelectReadReceiptsCache {
    /// By timeline, for as long as it's alive: the cells share nothing else.
    private static let caches = NSMapTable<TimelineViewModel.Context, SelectReadReceiptsCache>.weakToStrongObjects()
    
    private var receipts: SelectReadReceipts?
    private var cancellable: AnyCancellable?
    
    init(changes: some Publisher<Void, Never>) {
        cancellable = changes.sink { [weak self] in self?.receipts = nil }
    }
    
    static func receipts(in context: TimelineViewModel.Context) -> SelectReadReceipts {
        let cache = caches.object(forKey: context) ?? {
            let cache = SelectReadReceiptsCache(changes: context.$viewState.map { _ in })
            caches.setObject(cache, forKey: context)
            return cache
        }()
        return cache.receipts(in: context.viewState.timelineState.itemViewStates)
    }
    
    func receipts(in items: @autoclosure () -> [RoomTimelineItemViewState]) -> SelectReadReceipts {
        if let receipts {
            return receipts
        }
        let receipts = SelectReadReceipts(in: items())
        self.receipts = receipts
        return receipts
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
