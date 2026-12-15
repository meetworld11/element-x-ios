//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// The actions of the Select message menu (AC-C4): the upstream actions, narrowed for direct chats and without
/// editing after 15 minutes.
enum SelectMessageMenu {
    /// How long a message can be edited after it's sent (DMs and groups, enforced by the server too).
    static let editWindow: TimeInterval = 15 * 60
    /// The quick reactions on top of the menu: as many as its compact row shows.
    static let quickReactionCount = 4
    
    /// What a direct chat's menu may offer: answer, copy, forward, edit one's own, report someone else's.
    static func isAllowedInDM(_ action: TimelineItemMenuAction) -> Bool {
        switch action {
        case .reply, .copy, .forward, .edit, .editCaption, .addCaption, .report: true
        default: false
        }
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
            return !isDM || isAllowedInDM(action)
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
    
    /// All of these send `m.replace`.
    private static func isEdit(_ action: TimelineItemMenuAction) -> Bool {
        switch action {
        case .edit, .editCaption, .addCaption, .removeCaption: true
        default: false
        }
    }
}
