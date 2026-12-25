//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// The reason of a refusal or a removal as it goes through the server: «[city] comment». The code is shown in the
/// reader's language, the comment as written.
enum SelectModerationReason {
    enum Code: String, CaseIterable, Sendable {
        case city
        case profile
        case rules
        
        var title: String {
            switch self {
            case .city: SL10n.screenSelectGroupManagementDeclineReasonCity
            case .profile: SL10n.screenSelectGroupManagementDeclineReasonProfile
            case .rules: SL10n.screenSelectManagementRemoveReason
            }
        }
    }
    
    /// The string to send; empty without a code and a comment.
    static func encode(_ code: Code?, comment: String) -> String {
        let comment = comment.trimmingCharacters(in: .whitespacesAndNewlines)
        return [code.map { "[\($0.rawValue)]" }, comment.isEmpty ? nil : comment].compactMap(\.self).joined(separator: " ")
    }
    
    /// The text to show; a reason without a known code, e.g. from an older app, stays as it is.
    static func localized(_ reason: String) -> String {
        guard let match = reason.wholeMatch(of: /\[([a-z]+)\](?s:(.*))/), let code = Code(rawValue: String(match.1)) else { return reason }
        let comment = match.2.trimmingCharacters(in: .whitespacesAndNewlines)
        return comment.isEmpty ? code.title : "\(code.title). \(comment)"
    }
    
    /// A text of Element's that may quote a reason, e.g. «Анна удалила Олега: [rules]» in the timeline.
    static func localizedCodes(in text: String) -> String {
        Code.allCases.reduce(text) { $0.replacing("[\($1.rawValue)]", with: $1.title) }
    }
}
