//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

extension SuggestionItem {
    var selectAvatarURL: URL? {
        switch suggestionType {
        case .user(let user): user.avatarURL
        case .allUsers(let avatar): avatar.selectURL
        case .room(let room): room.avatar.selectURL
        }
    }
    
    /// The line under the name, without the server: everyone is on the same one.
    var selectNick: String? {
        subtitle.map { String($0.prefix { $0 != ":" }) }
    }
    
    /// How many characters of `selectNick` the user has typed; `nil` when the name matched instead.
    var selectMatchLength: Int? {
        let typed = "@" + rawSuggestionText
        guard !rawSuggestionText.isEmpty, let selectNick, selectNick.lowercased().hasPrefix(typed.lowercased()) else { return nil }
        return min(typed.count, selectNick.count)
    }
}
