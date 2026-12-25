//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// The texts of joins, renames and other events: without the gender of the person, and about a group rather than a room.
///
/// The timeline gets them from upstream ready-made, so they are recognised by upstream's own localized formats.
enum SelectSystemEventText {
    private struct Rule {
        /// The parts of upstream's text around the names.
        let literals: [String]
        /// Which argument is after each literal but the last one: translations change their order.
        let order: [Int]
        let text: ([String]) -> String
        
        init(_ upstreamText: String, text: @escaping ([String]) -> String) {
            var literals = [""]
            var order: [Int] = []
            for character in upstreamText {
                if let argument = SelectSystemEventText.argument(of: character) {
                    order.append(argument)
                    literals.append("")
                } else {
                    literals[literals.count - 1].append(character)
                }
            }
            self.literals = literals
            self.order = order
            self.text = text
        }
        
        /// The more of the text is fixed, the more certain the match: «удалил(а) название» before «удалил(а) …».
        var literalLength: Int {
            literals.reduce(0) { $0 + $1.count }
        }
        
        func apply(to body: String) -> String? {
            guard let prefix = literals.first, body.hasPrefix(prefix) else { return nil }
            var rest = body.dropFirst(prefix.count)
            var arguments = Array(repeating: "", count: order.count)
            for (index, argument) in order.enumerated() {
                let literal = literals[index + 1]
                let isLast = index == order.count - 1
                if isLast {
                    guard rest.hasSuffix(literal) else { return nil }
                    rest = rest.dropLast(literal.count)
                    arguments[argument] = String(rest)
                    rest = ""
                } else {
                    guard let range = rest.range(of: literal) else { return nil }
                    arguments[argument] = String(rest[..<range.lowerBound])
                    rest = rest[range.upperBound...]
                }
            }
            guard rest.isEmpty, arguments.allSatisfy({ !$0.isEmpty }) else { return nil }
            return text(arguments)
        }
    }
    
    /// Private use characters: no name or translation has them.
    private static let firstMarker: UInt32 = 0xE000
    
    /// The texts of the timeline.
    static func localized(_ body: String, isDM: Bool) -> String {
        let text = isDM ? body : rules.lazy.compactMap { $0.apply(to: body) }.first ?? body
        return SelectModerationReason.localizedCodes(in: text)
    }
    
    private static func marker(_ argument: UInt32) -> String {
        Unicode.Scalar(firstMarker + argument - 1).map { String(Character($0)) } ?? ""
    }
    
    private static func argument(of character: Character) -> Int? {
        guard let scalar = character.unicodeScalars.first, (firstMarker..<firstMarker + 3).contains(scalar.value) else { return nil }
        return Int(scalar.value - firstMarker)
    }
    
    /// By language: it changes only with a restart, but tests and snapshots switch it.
    private static var rulesByLanguage: [String: [Rule]] = [:]
    
    private static var rules: [Rule] {
        let language = Bundle.overrideLocalizations?.first ?? ""
        if let rules = rulesByLanguage[language] {
            return rules
        }
        let rules = makeRules().sorted { $0.literalLength > $1.literalLength }
        rulesByLanguage[language] = rules
        return rules
    }
    
    private static func makeRules() -> [Rule] {
        [
            .init(L10n.stateEventRoomJoin(marker(1))) { SL10n.screenSelectEventJoin($0[0]) },
            .init(L10n.stateEventRoomJoinByYou) { _ in SL10n.screenSelectEventJoinYou },
            .init(L10n.stateEventRoomLeave(marker(1))) { SL10n.screenSelectEventLeave($0[0]) },
            .init(L10n.stateEventRoomLeaveByYou) { _ in SL10n.screenSelectEventLeaveYou },
            .init(L10n.stateEventRoomCreated(marker(1))) { SL10n.screenSelectEventCreated($0[0]) },
            .init(L10n.stateEventRoomCreatedByYou) { _ in SL10n.screenSelectEventCreatedYou },
            .init(L10n.stateEventRoomInvite(marker(1), marker(2))) { SL10n.screenSelectEventInvite($0[0], $0[1]) },
            .init(L10n.stateEventRoomInviteYou(marker(1))) { SL10n.screenSelectEventInviteYou($0[0]) },
            .init(L10n.stateEventRoomInviteAccepted(marker(1))) { SL10n.screenSelectEventInviteAccepted($0[0]) },
            .init(L10n.stateEventRoomReject(marker(1))) { SL10n.screenSelectEventInviteDeclined($0[0]) },
            .init(L10n.stateEventRoomRemove(marker(1), marker(2))) { SL10n.screenSelectEventRemove($0[0], $0[1]) },
            .init(L10n.stateEventRoomRemoveWithReason(marker(1), marker(2), marker(3))) { SL10n.screenSelectEventRemoveReason($0[0], $0[1], $0[2]) },
            .init(L10n.stateEventRoomRemoveByYou(marker(1))) { SL10n.screenSelectEventRemoveYou($0[0]) },
            .init(L10n.stateEventRoomRemoveByYouWithReason(marker(1), marker(2))) { SL10n.screenSelectEventRemoveYouReason($0[0], $0[1]) },
            .init(L10n.stateEventRoomBan(marker(1), marker(2))) { SL10n.screenSelectEventBan($0[0], $0[1]) },
            .init(L10n.stateEventRoomBanWithReason(marker(1), marker(2), marker(3))) { SL10n.screenSelectEventBanReason($0[0], $0[1], $0[2]) },
            .init(L10n.stateEventRoomUnban(marker(1), marker(2))) { SL10n.screenSelectEventUnban($0[0], $0[1]) },
            .init(L10n.stateEventRoomKnock(marker(1))) { SL10n.screenSelectEventKnock($0[0]) },
            .init(L10n.stateEventRoomKnockAccepted(marker(1), marker(2))) { SL10n.screenSelectEventKnockAccepted($0[0], $0[1]) },
            .init(L10n.stateEventRoomKnockAcceptedByYou(marker(1))) { SL10n.screenSelectEventKnockAcceptedYou($0[0]) },
            .init(L10n.stateEventRoomKnockDenied(marker(1), marker(2))) { SL10n.screenSelectEventKnockDenied($0[0], $0[1]) },
            .init(L10n.stateEventRoomKnockDeniedYou(marker(1))) { SL10n.screenSelectEventKnockDeniedYou($0[0]) },
            .init(L10n.stateEventRoomKnockRetracted(marker(1))) { SL10n.screenSelectEventKnockRetracted($0[0]) },
            .init(L10n.stateEventRoomNameChanged(marker(1), marker(2))) { SL10n.screenSelectEventName($0[1]) },
            .init(L10n.stateEventRoomNameChangedByYou(marker(1))) { SL10n.screenSelectEventNameYou($0[0]) },
            .init(L10n.stateEventRoomNameRemoved(marker(1))) { _ in SL10n.screenSelectEventNameRemoved },
            .init(L10n.stateEventRoomAvatarChanged(marker(1))) { _ in SL10n.screenSelectEventCover },
            .init(L10n.stateEventRoomAvatarChangedByYou) { _ in SL10n.screenSelectEventCoverYou },
            .init(L10n.stateEventRoomAvatarRemoved(marker(1))) { _ in SL10n.screenSelectEventCoverRemoved },
            .init(L10n.stateEventRoomAvatarRemovedByYou) { _ in SL10n.screenSelectEventCoverRemovedYou },
            .init(L10n.stateEventRoomTopicChanged(marker(1), marker(2))) { SL10n.screenSelectEventTopic($0[1]) },
            .init(L10n.stateEventRoomTopicChangedByYou(marker(1))) { SL10n.screenSelectEventTopicYou($0[0]) },
            .init(L10n.stateEventRoomTopicRemoved(marker(1))) { _ in SL10n.screenSelectEventTopicRemoved },
            .init(L10n.stateEventRoomTopicRemovedByYou) { _ in SL10n.screenSelectEventTopicRemovedYou },
            .init(L10n.stateEventRoomPinnedEventsPinned(marker(1))) { SL10n.screenSelectEventPinned($0[0]) },
            .init(L10n.stateEventRoomPinnedEventsUnpinned(marker(1))) { SL10n.screenSelectEventUnpinned($0[0]) },
            .init(L10n.stateEventRoomPinnedEventsChanged(marker(1))) { SL10n.screenSelectEventPins($0[0]) },
            .init(L10n.stateEventAvatarUrlChanged(marker(1))) { SL10n.screenSelectEventPhoto($0[0]) },
            .init(L10n.stateEventDisplayNameChangedFrom(marker(1), marker(2), marker(3))) { SL10n.screenSelectEventRenamed($0[1], $0[2]) },
            .init(L10n.stateEventDisplayNameSet(marker(1), marker(2))) { SL10n.screenSelectEventNameSet($0[0], $0[1]) },
            .init(L10n.stateEventDisplayNameRemoved(marker(1), marker(2))) { SL10n.screenSelectEventNameUnset($0[1]) },
            .init(L10n.stateEventPromotedToAdministrator(marker(1))) { SL10n.screenSelectEventAdmin($0[0]) },
            .init(L10n.stateEventPromotedToModerator(marker(1))) { SL10n.screenSelectEventModerator($0[0]) },
            .init(L10n.stateEventDemotedToModerator(marker(1))) { SL10n.screenSelectEventDemotedModerator($0[0]) },
            .init(L10n.stateEventDemotedToMember(marker(1))) { SL10n.screenSelectEventDemotedMember($0[0]) }
        ]
    }
}
