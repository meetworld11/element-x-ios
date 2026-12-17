//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// What the Select chat reads from the upstream timeline.
extension TimelineViewState {
    /// Whether `itemID` is the first item of a direct chat loaded to its start: the encryption notice is over it.
    func isSelectChatStart(_ itemID: TimelineItemIdentifier) -> Bool {
        isDM && timelineState.paginationState.backward == .endReached && timelineState.itemViewStates.first?.identifier == itemID
    }
    
    /// A direct chat nobody has written in yet: the timeline has only its creation (Figma «Личный чат: первый вход» 1:4762).
    var isSelectChatEmpty: Bool {
        // No items at all means that they are still loading.
        guard isDM, timelineState.isLive, timelineState.paginationState.backward == .endReached, !timelineState.itemViewStates.isEmpty else { return false }
        return timelineState.itemViewStates.allSatisfy { itemState in
            switch itemState.type {
            case .state, .group, .separator, .readMarker, .paginationIndicator, .timelineStart: true
            default: false
            }
        }
    }
    
    /// The other person of a direct chat; `nil` in groups and until the members have loaded.
    var selectPartnerID: String? {
        guard isDM else { return nil }
        let others = members.keys.filter { $0 != ownUserID && !SelectBot.isBot($0, ownUserID: ownUserID) }
        return others.count == 1 ? others.first : nil
    }
}
