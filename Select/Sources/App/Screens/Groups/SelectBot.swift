//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// The Select moderation bot: it creates the platform's groups and runs their membership.
enum SelectBot {
    /// `@select` on the server of `userID`.
    static func userID(onServerOf userID: String) -> String {
        let serverName = userID.split(separator: ":", maxSplits: 1).last.map(String.init) ?? ""
        return "@select:\(serverName)"
    }
}
