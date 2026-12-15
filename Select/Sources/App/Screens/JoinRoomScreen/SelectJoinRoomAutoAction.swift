//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// What the Select join screen does by itself (§3.2, AC-C16): a direct chat opens at once, a group the user asked
/// to join (or the bot invited them to) joins after a grace period for the server's own join.
struct SelectJoinRoomAutoAction {
    /// How long a group invite waits for the server to join the user before the app joins.
    static let groupGracePeriod: TimeInterval = 10
    
    /// The Select moderation bot, the creator of the platform's groups.
    let botUserID: String
    
    /// The bot of the server `userID` is on: `@select:<server name>`.
    init(userID: String) {
        let serverName = userID.split(separator: ":", maxSplits: 1).last.map(String.init) ?? ""
        botUserID = "@select:\(serverName)"
    }
    
    /// The action to send `elapsed` seconds after `mode` was reached, `nil` for none (yet).
    func action(for mode: JoinRoomScreenMode,
                roomCreator: String?,
                inviter: String?,
                myStatus: SelectMyGroupStatus?,
                elapsed: TimeInterval) -> JoinRoomScreenViewAction? {
        guard isAutomatic(mode, roomCreator: roomCreator, inviter: inviter, myStatus: myStatus) else { return nil }
        if mode == .invited(isDM: true) || elapsed >= Self.groupGracePeriod {
            return .acceptInvite
        }
        return nil
    }
    
    /// Whether the screen joins by itself, now or after the grace period.
    func isAutomatic(_ mode: JoinRoomScreenMode, roomCreator: String?, inviter: String?, myStatus: SelectMyGroupStatus?) -> Bool {
        switch mode {
        case .invited(isDM: true):
            true
        case .invited(isDM: false):
            // Only the exact bot ID: a member can name themselves «Модерация Select».
            roomCreator == botUserID && (inviter == botUserID || myStatus == .knocked || myStatus == .invited)
        default:
            false
        }
    }
}
