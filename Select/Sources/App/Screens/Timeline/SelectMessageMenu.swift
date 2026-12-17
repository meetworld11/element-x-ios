//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// The actions of the Select message menu (AC-C4): the upstream actions, narrowed and without editing
/// after 15 minutes, and «Написать лично» in groups.
enum SelectMessageMenu {
    enum Item: Hashable, Identifiable {
        case upstream(TimelineItemMenuAction)
        /// Opens the direct chat with the author.
        case writePrivately
        
        var id: Self {
            self
        }
    }
    
    /// How long a message can be edited after it's sent (DMs and groups, enforced by the server too).
    static let editWindow: TimeInterval = 15 * 60
    /// The quick reactions on top of the menu: the first of the frame's (2004:342), as many as the menu's compact row shows.
    static let quickReactions = ["👍️", "😍", "😂", "🔥"]
    
    /// What a direct chat's menu may offer: answer, copy, forward, edit one's own, report someone else's.
    static func isAllowedInDM(_ action: TimelineItemMenuAction) -> Bool {
        switch action {
        case .reply, .copy, .forward, .edit, .editCaption, .addCaption, .report: true
        default: false
        }
    }
    
    /// The frames have no links to messages and no translation (1:6911); pinning and deleting stay for those who may.
    static func isAllowedInGroup(_ action: TimelineItemMenuAction) -> Bool {
        switch action {
        case .copyPermalink, .translate: false
        default: true
        }
    }
    
    /// The menu in the order of Figma (1:689, 1:6911): answer, copy, forward, write privately, edit, then the rest, and the complaint last.
    static func items(from upstream: TimelineItemMenuActions?, for item: EventBasedTimelineItemProtocol, isDM: Bool, now: Date = .now) -> [Item] {
        let actions = actions(from: upstream, for: item, isDM: isDM, now: now)
        guard !actions.isEmpty else { return [] }
        var items = actions.map(Item.upstream)
        if SelectWritePrivately.isOffered(for: item, isDM: isDM) {
            items.append(.writePrivately)
        }
        // Equal ranks keep the upstream order.
        return items.enumerated()
            .sorted { (rank(of: $0.element), $0.offset) < (rank(of: $1.element), $1.offset) }
            .map(\.element)
    }
    
    static func actions(from upstream: TimelineItemMenuActions?,
                        for item: EventBasedTimelineItemProtocol,
                        isDM: Bool,
                        now: Date = .now) -> [TimelineItemMenuAction] {
        guard let upstream else { return [] }
        let isEditExpired = now.timeIntervalSince(item.timestamp) > editWindow
        return (upstream.actions + upstream.secondaryActions).filter { action in
            if isEditExpired, isEdit(action) {
                return false
            }
            return isDM ? isAllowedInDM(action) : isAllowedInGroup(action)
        }
    }
    
    /// The Figma title and SF Symbol of the menu's main actions; the rest keep the upstream label.
    static func title(of action: TimelineItemMenuAction) -> (text: String, systemImage: String)? {
        switch action {
        case .reply: (SL10n.actionSelectReply, "arrowshape.turn.up.left")
        case .copy: (SL10n.actionSelectCopyMessage, "doc.on.doc")
        case .forward: (SL10n.actionSelectForward, "arrowshape.turn.up.right")
        case .edit: (SL10n.actionSelectEdit, "pencil")
        case .report: (SL10n.actionSelectReport, "flag")
        default: nil
        }
    }
    
    private static func rank(of item: Item) -> Int {
        switch item {
        case .upstream(.reply): 0
        case .upstream(.copy): 1
        case .upstream(.forward): 2
        case .writePrivately: 3
        case .upstream(.edit): 4
        case .upstream(.report): 6
        case .upstream: 5
        }
    }
    
    /// All of these send `m.replace`.
    private static func isEdit(_ action: TimelineItemMenuAction) -> Bool {
        switch action {
        case .edit, .editCaption, .addCaption, .removeCaption: true
        default: false
        }
    }
}
