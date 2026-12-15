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
    
    /// Whether `userID` is the bot of the server `ownUserID` is on: it isn't shown as a member anywhere (AC-C18).
    static func isBot(_ userID: String, ownUserID: String) -> Bool {
        userID == self.userID(onServerOf: ownUserID)
    }
    
    /// The suggestions without the bot: nobody mentions it.
    static func filter(_ suggestions: [SuggestionItem], ownUserID: String) -> [SuggestionItem] {
        suggestions.filter { suggestion in
            if case .user(let user) = suggestion.suggestionType {
                return !isBot(user.id, ownUserID: ownUserID)
            }
            return true
        }
    }
}
