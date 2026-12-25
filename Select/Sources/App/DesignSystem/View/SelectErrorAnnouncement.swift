//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

extension View {
    /// Has VoiceOver read an error out when it appears or changes.
    ///
    /// Goes on a view that is there without the error too.
    func selectAnnouncesError(_ message: String?) -> some View {
        onChange(of: message) { _, message in
            guard let message, !message.isEmpty else { return }
            var announcement = AttributedString(message)
            // The focus returning to the field would cut a default one off.
            announcement.accessibilitySpeechAnnouncementPriority = .high
            AccessibilityNotification.Announcement(announcement).post()
        }
    }
}
