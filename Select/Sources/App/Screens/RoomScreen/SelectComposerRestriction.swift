//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// Why a notice stands in for the composer.
enum SelectComposerRestriction {
    /// The user blocked the other person (Figma 1:4161).
    case blocked
    /// The user can't write in the direct chat (Figma 1:770). Not because of «Кто может писать мне лично»: the server applies it to new chats only.
    case directChat
    /// Only some members write in the group (Figma 1:626).
    case group
    
    /// `nil` when the user can write.
    init?(canSendMessage: Bool, isDM: Bool, isPartnerBlocked: Bool) {
        if isPartnerBlocked {
            self = .blocked
        } else if !canSendMessage {
            self = isDM ? .directChat : .group
        } else {
            return nil
        }
    }
    
    var title: String? {
        switch self {
        case .blocked: SL10n.screenSelectRoomCantWriteTitle
        case .directChat, .group: nil
        }
    }
    
    var text: String {
        switch self {
        case .blocked: SL10n.screenSelectRoomCantWriteBlocked
        case .directChat: SL10n.screenSelectRoomCantWriteDirect
        case .group: SL10n.screenSelectRoomCantWriteGroup
        }
    }
}
