//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// «Написать лично» in the message menu of a group, and the group roles shown there (AC-C10).
enum SelectWritePrivately {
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
