//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
@testable import ElementX
import Foundation
import Testing

struct SelectTimelineEventsTests {
    static let alice = TimelineItemSender(id: "@alice:select.test")
    static let olga = TimelineItemSender(id: "@olga:select.test")
    static let igor = TimelineItemSender(id: "@igor:select.test")
    
    // MARK: - Read receipts
    
    @Test("The receipts of later messages and their authors count as readers of an earlier one, each person once")
    func readers() {
        let first = text("Буду в 21:00", from: Self.alice)
        let second = text("И не один", from: Self.alice, readBy: [Self.igor])
        let reply = text("Жду", from: Self.olga, readBy: [Self.igor])
        let last = text("Выхожу", from: Self.alice)
        let receipts = SelectReadReceipts(in: [first, second, reply, last].map(viewState))
        
        #expect(receipts.readers(of: first).map(\.userID) == [Self.igor.id, Self.olga.id])
        #expect(receipts.readers(of: last).isEmpty)
    }
    
    @Test("Someone who joined later hasn't read anything by that")
    func stateEventIsNoReceipt() {
        let message = text("Буду в 21:00", from: Self.alice)
        let receipts = SelectReadReceipts(in: [viewState(message), viewState(state("Игорь вступил", by: Self.igor))])
        
        #expect(receipts.readers(of: message).isEmpty)
    }
    
    @Test("«Прочитали» belongs to the last of one's own messages, whoever writes after it")
    func lastOwnMessage() {
        let first = text("Буду в 21:00", from: Self.alice)
        let second = text("И не один", from: Self.alice)
        let receipts = SelectReadReceipts(in: [first, second, text("Жду", from: Self.olga)].map(viewState))
        
        #expect(!receipts.isLastOwnMessage(first))
        #expect(receipts.isLastOwnMessage(second))
    }
    
    @Test("The receipts are counted once until the timeline changes, then again")
    func receiptsCache() {
        let message = text("Буду в 21:00", from: Self.alice)
        let changes = PassthroughSubject<Void, Never>()
        let cache = SelectReadReceiptsCache(changes: changes)
        var items = [viewState(message)]
        var countingCount = 0
        func timeline() -> [RoomTimelineItemViewState] {
            countingCount += 1
            return items
        }
        
        #expect(cache.receipts(in: timeline()).readers(of: message).isEmpty)
        #expect(cache.receipts(in: timeline()).isLastOwnMessage(message))
        #expect(countingCount == 1)
        
        items.append(viewState(text("Жду", from: Self.olga)))
        changes.send()
        
        #expect(cache.receipts(in: timeline()).readers(of: message).map(\.userID) == [Self.olga.id])
        #expect(countingCount == 2)
    }
    
    // MARK: - Events
    
    @Test("Up to eight events show each on its row, more are folded; a direct chat hides the ones that created it")
    func presentation() {
        #expect(SelectSystemEvents.presentation(count: 1, isDM: false, isAtStart: true) == .rows)
        #expect(SelectSystemEvents.presentation(count: 8, isDM: false, isAtStart: false) == .rows)
        #expect(SelectSystemEvents.presentation(count: 9, isDM: false, isAtStart: false) == .folded)
        #expect(SelectSystemEvents.presentation(count: 4, isDM: true, isAtStart: true) == .hidden)
        #expect(SelectSystemEvents.presentation(count: 1, isDM: true, isAtStart: false) == .rows)
    }
    
    @Test("Only dates may be before the start of a chat; an older page not loaded yet means it isn't the start")
    func start() {
        let date = viewState(SeparatorRoomTimelineItem(id: .randomVirtual, timestamp: .mock))
        let created = state("Чат создан", by: Self.alice)
        let message = text("Привет", from: Self.alice)
        
        #expect(SelectSystemEvents.isAtStart(created.id, in: [date, viewState(created), viewState(message)]))
        #expect(!SelectSystemEvents.isAtStart(created.id, in: [date, viewState(message), viewState(created)]))
        #expect(!SelectSystemEvents.isAtStart(created.id, in: [viewState(PaginationIndicatorRoomTimelineItem(position: .start)), date, viewState(created)]))
        #expect(!SelectSystemEvents.isAtStart(created.id, in: [date, viewState(message)]))
    }
    
    @Test("An unreadable message right after events is set apart from them, not from messages or another one")
    func afterEvents() {
        let first = encrypted()
        let second = encrypted()
        let items = [viewState(state("Игорь вступил", by: Self.igor)), viewState(first), viewState(second)]
        
        #expect(SelectSystemEvents.isAfterEvents(first.id, in: items))
        #expect(!SelectSystemEvents.isAfterEvents(second.id, in: items))
        #expect(!SelectSystemEvents.isAfterEvents(first.id, in: [viewState(text("Жду", from: Self.olga)), viewState(first)]))
        #expect(!SelectSystemEvents.isAfterEvents(first.id, in: [viewState(first)]))
    }
    
    @Test("A call in a group tells how many are in it, then that it ended; a direct one can be declined")
    func calls() {
        let members = ["@olga:select.test", "@igor:select.test"]
        
        #expect(callText(.active(activeMembers: members, isJoined: false, callStartTimestamp: nil), isDM: false)
            == SL10n.screenSelectTimelineCallStartedMembers(SL10n.screenSelectGroupMembers(2)))
        #expect(callText(.active(activeMembers: members, isJoined: false, callStartTimestamp: nil), isDM: true) == SL10n.screenSelectTimelineCallStarted)
        #expect(callText(.tombstoned(isDeclinedByMe: false, isDeclined: true), isDM: false) == SL10n.screenSelectTimelineCallEnded)
        #expect(callText(.tombstoned(isDeclinedByMe: false, isDeclined: true), isDM: true) == L10n.commonCallDeclined)
        #expect(callText(.tombstoned(isDeclinedByMe: true, isDeclined: true), isDM: true) == L10n.commonCallYouDeclined)
    }
    
    @Test("An unreadable message waits for its key, was never meant for the user, or failed",
          arguments: [(EncryptedRoomTimelineItem.EncryptionType.unknown, SelectUndecryptableReason.waitingForKey),
                      (.megolmV1AesSha2(sessionID: "1", cause: .unknown), .waitingForKey),
                      (.megolmV1AesSha2(sessionID: "1", cause: .sentBeforeWeJoined), .noAccess),
                      (.megolmV1AesSha2(sessionID: "1", cause: .insecureDevice), .failed),
                      (.megolmV1AesSha2(sessionID: "1", cause: .historicalMessageAndBackupDisabled), .failed)])
    func undecryptable(encryptionType: EncryptedRoomTimelineItem.EncryptionType, reason: SelectUndecryptableReason) {
        #expect(SelectUndecryptableReason(encryptionType) == reason)
    }
    
    // MARK: - Helpers
    
    private func viewState(_ item: RoomTimelineItemProtocol) -> RoomTimelineItemViewState {
        RoomTimelineItemViewState(item: item, groupStyle: .single)
    }
    
    private func text(_ body: String, from sender: TimelineItemSender, readBy readers: [TimelineItemSender] = []) -> TextRoomTimelineItem {
        TextRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: sender == Self.alice, isEditable: false, canBeRepliedTo: true,
                             sender: sender, content: .init(body: body),
                             properties: .init(orderedReadReceipts: readers.map { ReadReceipt(userID: $0.id, formattedTimestamp: nil) }))
    }
    
    private func state(_ body: String, by sender: TimelineItemSender) -> StateRoomTimelineItem {
        StateRoomTimelineItem(id: .randomEvent, body: body, timestamp: .mock, isOutgoing: false, isEditable: false, canBeRepliedTo: false, sender: sender)
    }
    
    private func encrypted() -> EncryptedRoomTimelineItem {
        EncryptedRoomTimelineItem(id: .randomEvent, body: "", encryptionType: .unknown, timestamp: .mock, isOutgoing: false, isEditable: false,
                                  canBeRepliedTo: false, sender: Self.olga)
    }
    
    private func callText(_ state: CallNotificationRoomTimelineItem.CallState, isDM: Bool) -> String {
        SelectSystemEvents.text(of: .init(id: .randomEvent, timestamp: .mock, sender: Self.olga, isDM: isDM, isVoiceCall: false, callState: state))
    }
}
