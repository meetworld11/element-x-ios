//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A reaction under a message: the emoji and the count (Figma `Reaction pill`, 2014:39; 1:6792).
struct SelectReactionPill: View {
    let emoji: String
    let count: Int
    /// The current user reacted with this emoji.
    var isSelected = false
    var action: () -> Void = { }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.s6) {
                Text(emoji)
                    .font(.select.bodySecondary)
                Text("\(count)")
                    .font(.select.bodySecondaryEmphasis)
                    .foregroundStyle(isSelected ? .select.accent : .select.textPrimary)
            }
            .padding(.horizontal, Spacing.s14)
            .frame(minHeight: 44)
            .background(isSelected ? Color.select.bubbleOwn : Color.select.bubbleIncoming, in: Capsule(style: .circular))
            .overlay {
                Capsule(style: .circular)
                    .strokeBorder(isSelected ? Color.select.accent : Color.select.borderDivider, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}

// MARK: - Previews

struct SelectReactionPill_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        HStack(spacing: Spacing.s8) {
            SelectReactionPill(emoji: "👍", count: 4)
            SelectReactionPill(emoji: "👍", count: 4, isSelected: true)
            SelectReactionPill(emoji: "🔥", count: 12)
        }
        .padding(Spacing.s16)
        .background(Color.select.bgTimeline)
        .previewLayout(.sizeThatFits)
    }
}
