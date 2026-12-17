//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// «Написать лично» in a group's timeline, and the group roles shown there (AC-C10).
enum SelectWritePrivately {
    /// The button is under the last message of a run by anyone else in a group, whatever their role.
    static func isOffered(for item: EventBasedTimelineItemProtocol, isDM: Bool, groupStyle: TimelineGroupStyle) -> Bool {
        isOffered(for: item, isDM: isDM) && (groupStyle == .last || groupStyle == .single)
    }
    
    /// The message menu has it for every message of anyone else in a group.
    static func isOffered(for item: EventBasedTimelineItemProtocol, isDM: Bool) -> Bool {
        !item.isOutgoing && !isDM
    }
    
    /// Admin from power level 100, moderator from 50, then a Manager of the platform; nothing for the other members.
    static func role(powerLevel: Int64?, platformRole: SelectPlatformRole?) -> SelectRoleBadge.Role? {
        switch powerLevel ?? 0 {
        case 100...: .admin
        case 50...: .moderator
        default: platformRole == .manager ? .manager : nil
        }
    }
}
