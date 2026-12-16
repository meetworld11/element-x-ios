//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// The group roles shown in the timeline: the senders «Написать лично» is offered for (AC-C10).
enum SelectWritePrivately {
    /// Admin from power level 100, moderator from 50, then a Manager of the platform; nothing for the other members.
    static func role(powerLevel: Int64?, platformRole: SelectPlatformRole?) -> SelectRoleBadge.Role? {
        switch powerLevel ?? 0 {
        case 100...: .admin
        case 50...: .moderator
        default: platformRole == .manager ? .manager : nil
        }
    }
}
