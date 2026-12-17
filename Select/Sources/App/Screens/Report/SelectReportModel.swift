//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Observation

/// What a complaint is about: a message with its room, or a user from their profile.
struct SelectReportTarget: Identifiable, Equatable {
    let targetUserID: String
    /// For the title; without it the sheet says «пользователь».
    var name: String?
    var roomID: String?
    var eventID: String?
    /// The reported message and up to 10 before it, decrypted on the device: the server can't read them.
    var messages: [SelectComplaintMessage] = []
    
    var id: String {
        eventID ?? targetUserID
    }
}

/// A complaint to the platform (Figma «Жалоба»): the reason, an optional comment, then `POST /complaints`.
@MainActor @Observable
final class SelectReportModel {
    enum Reason: String, CaseIterable {
        case spam
        case abuse
        case fraud
        case minor
        case other
        
        var title: String {
            switch self {
            case .spam: SL10n.screenSelectReportReasonSpam
            case .abuse: SL10n.screenSelectReportReasonAbuse
            case .minor: SL10n.screenSelectReportReasonMinor
            case .fraud: SL10n.screenSelectReportReasonFraud
            case .other: SL10n.screenSelectReportReasonOther
            }
        }
    }
    
    enum State: Equatable {
        case editing
        case sending
        case sent
        case failed
    }
    
    static let previousMessageLimit = 10
    
    let target: SelectReportTarget
    var reason: Reason?
    var comment = ""
    private(set) var state = State.editing
    
    @ObservationIgnored private let apiClient: SelectAPIClientProtocol
    
    init(target: SelectReportTarget, apiClient: SelectAPIClientProtocol) {
        self.target = target
        self.apiClient = apiClient
    }
    
    /// The request for the form: a profile complaint carries no messages (AC-C11).
    var request: SelectComplaintRequest? {
        guard let reason else { return nil }
        let comment = comment.trimmingCharacters(in: .whitespacesAndNewlines)
        return SelectComplaintRequest(targetUserID: target.targetUserID,
                                      roomID: target.roomID,
                                      eventID: target.eventID,
                                      reason: reason.rawValue,
                                      comment: comment.isEmpty ? nil : comment,
                                      messages: target.eventID == nil ? nil : target.messages)
    }
    
    func send() async {
        guard let request, state != .sending else { return }
        state = .sending
        switch await apiClient.createComplaint(request, attachments: []) {
        case .success:
            state = .sent
        case .failure(let error):
            MXLog.error("Failed sending a complaint: \(error)")
            state = .failed
        }
    }
    
    /// Back to the form after the alert.
    func dismissFailure() {
        if state == .failed {
            state = .editing
        }
    }
    
    /// The reported message and up to 10 messages before it, from the loaded timeline: text only, never state
    /// events (AC-C11).
    static func messages(reporting eventID: String, in items: [RoomTimelineItemViewState]) -> [SelectComplaintMessage] {
        let messages = items.compactMap(complaintMessage)
        guard let index = messages.firstIndex(where: { $0.eventID == eventID }) else { return [] }
        return Array(messages[max(0, index - previousMessageLimit)...index])
    }
    
    private static func complaintMessage(_ item: RoomTimelineItemViewState) -> SelectComplaintMessage? {
        let message: (any EventBasedTimelineItemProtocol, String)? = switch item.type {
        case .text(let text): (text, text.body)
        case .notice(let notice): (notice, notice.body)
        case .emote(let emote): (emote, emote.body)
        default: nil
        }
        guard let (event, body) = message, let eventID = event.id.eventID else { return nil }
        return SelectComplaintMessage(eventID: eventID, senderID: event.sender.id, sentAt: event.timestamp, body: body)
    }
}
