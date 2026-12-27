//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The message a bubble replies to (Figma «Группа: ответ, пересылка, реакции» 1:6792); a tap goes to it.
struct SelectReplyQuote: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// `nil` while the message is loading.
    let preview: SelectReplyPreview?
    var isOutgoing = false
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                Text(preview?.sender ?? SL10n.screenSelectReplyLoading)
                    .font(.select.captionEmphasis)
                    .foregroundStyle(accent)
                Text(preview?.text ?? SL10n.screenSelectReplyLoading)
                    .font(.select.bodySecondary)
                    .foregroundStyle(isOutgoing ? .select.bubbleOwnText : .select.textSecondary)
            }
            .lineLimit(dynamicTypeSize.isAccessibilitySize ? 2 : 1)
            .redacted(reason: preview == nil ? .placeholder : [])
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, Spacing.s12)
            .padding(.trailing, Spacing.s12)
            .padding(.vertical, Spacing.s6)
            .background(accent.opacity(0.12))
            .overlay(alignment: .leading) {
                accent
                    .frame(width: 3)
            }
            .clipShape(RoundedRectangle(cornerRadius: Radius.segmentThumb / 2, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
    }
    
    private var accent: Color {
        if isOutgoing {
            .select.bubbleOwnText
        } else {
            // The colour of the one who's answered, as over their messages.
            preview.map { SelectTint.of($0.senderName).text } ?? .select.accent
        }
    }
    
    private var accessibilityLabel: String {
        guard let preview else { return SL10n.screenSelectReplyLoading }
        return SL10n.a11ySelectInReplyTo(preview.sender, preview.text)
    }
}
