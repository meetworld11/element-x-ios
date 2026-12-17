//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// The rows that aren't messages (Figma 1:5875): how a run of events is shown, and the texts of calls and undecryptable messages.
enum SelectSystemEvents {
    enum Presentation: Equatable {
        /// The events that created a direct chat: `SelectTimelineStart` says what matters there (1:4762).
        case hidden
        case rows
        /// Too many to show at once, e.g. the joins of a large group.
        case folded
    }
    
    /// The frame shows eight rows in a row.
    static let maxRowCount = 8
    
    static func presentation(count: Int, isDM: Bool, isAtStart: Bool) -> Presentation {
        if isDM, isAtStart {
            .hidden
        } else {
            count > maxRowCount ? .folded : .rows
        }
    }
    
    /// Whether only dates are before the item. An older page not loaded yet has its indicator there.
    static func isAtStart(_ id: TimelineItemIdentifier, in items: [RoomTimelineItemViewState]) -> Bool {
        guard let index = items.firstIndex(where: { $0.id == id.uniqueID }) else { return false }
        return items[..<index].allSatisfy { item in
            switch item.type {
            case .separator: true
            default: false
            }
        }
    }
    
    static func isAfterEvents(_ id: TimelineItemIdentifier, in items: [RoomTimelineItemViewState]) -> Bool {
        guard let index = items.firstIndex(where: { $0.id == id.uniqueID }), index > 0 else { return false }
        return switch items[index - 1].type {
        case .state, .group, .callNotification, .callInvite: true
        default: false
        }
    }
    
    static func text(of call: CallNotificationRoomTimelineItem) -> String {
        switch call.callState {
        case .active(let members, _, _):
            call.isDM ? SL10n.screenSelectTimelineCallStarted : SL10n.screenSelectTimelineCallStartedMembers(SL10n.screenSelectGroupMembers(members.count))
        case .tombstoned(let isDeclinedByMe, _) where call.isDM && isDeclinedByMe: L10n.commonCallYouDeclined
        case .tombstoned(_, let isDeclined) where call.isDM && isDeclined: L10n.commonCallDeclined
        case .tombstoned: SL10n.screenSelectTimelineCallEnded
        }
    }
}

/// Why a message can't be read: its key may still come, the user has no right to it, or decrypting failed.
enum SelectUndecryptableReason {
    case waitingForKey
    case noAccess
    case failed
    
    /// The same causes for which upstream waits for the key.
    init(_ encryptionType: EncryptedRoomTimelineItem.EncryptionType) {
        self = switch encryptionType {
        case .megolmV1AesSha2(_, .unknown), .olmV1Curve25519AesSha2, .unknown: .waitingForKey
        case .megolmV1AesSha2(_, .sentBeforeWeJoined): .noAccess
        case .megolmV1AesSha2: .failed
        }
    }
    
    var text: String {
        switch self {
        case .waitingForKey: SL10n.screenSelectTimelineWaitingForKey
        case .noAccess: SL10n.screenSelectTimelineNoAccess
        case .failed: SL10n.screenSelectTimelineUndecryptable
        }
    }
}
