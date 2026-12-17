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
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                Text(preview?.sender ?? SL10n.screenSelectReplyLoading)
                    .font(.select.captionEmphasis)
                    .foregroundStyle(.select.accent)
                Text(preview?.text ?? SL10n.screenSelectReplyLoading)
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textSecondary)
            }
            .lineLimit(dynamicTypeSize.isAccessibilitySize ? 2 : 1)
            .redacted(reason: preview == nil ? .placeholder : [])
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, Spacing.s16)
            .padding(.trailing, Spacing.s12)
            .padding(.vertical, Spacing.s8)
            // Not `bgInput`: in the dark theme it's the colour of the incoming bubble.
            .background(.select.bgTimeline)
            .overlay(alignment: .leading) {
                Color.select.accent
                    .frame(width: 4)
            }
            .clipShape(RoundedRectangle(cornerRadius: Radius.avatarSmall, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
    }
    
    private var accessibilityLabel: String {
        guard let preview else { return SL10n.screenSelectReplyLoading }
        return SL10n.a11ySelectInReplyTo(preview.sender, preview.text)
    }
}
