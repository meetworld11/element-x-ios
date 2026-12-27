//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A reaction to a message, in its bubble: the emoji and the count (Figma `Reaction pill`, 2014:39; 1:6792).
struct SelectReactionPill: View {
    /// What the pill is on.
    enum Placement {
        case incomingBubble
        case outgoingBubble
        case photo
        /// A message of emoji alone has no bubble.
        case timeline
    }
    
    let emoji: String
    let count: Int
    /// The current user reacted with this emoji.
    var isSelected = false
    var placement = Placement.incomingBubble
    var action: () -> Void = { }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.s4) {
                Text(emoji)
                    .font(.select.bodySecondary)
                Text("\(count)")
                    .font(.select.captionEmphasis)
                    .foregroundStyle(foreground)
                    .contentTransition(.numericText(value: Double(count)))
            }
            .padding(.horizontal, Spacing.s10)
            .frame(minHeight: 28)
            .background(background, in: Capsule(style: .circular))
            .contentShape(Rectangle().inset(by: -Spacing.s6))
        }
        .buttonStyle(SelectPressedPillStyle())
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
    
    private var foreground: Color {
        switch placement {
        case .outgoingBubble: isSelected ? .select.bubbleOwn : .select.bubbleOwnText
        case _ where isSelected: .select.textOnAccent
        case .photo: .select.textOnImage
        case .incomingBubble, .timeline: .select.textPrimary
        }
    }
    
    private var background: Color {
        switch placement {
        // Any lighter, and the count would be too faint on it.
        case .outgoingBubble: isSelected ? .select.bubbleOwnText : .select.bubbleOwnText.opacity(0.12)
        case _ where isSelected: .select.accent
        case .photo: .select.overlayImage.opacity(0.5)
        case .incomingBubble: .select.accentSubtle
        case .timeline: .select.bubbleIncoming
        }
    }
}

private struct SelectPressedPillStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.9 : 1)
            .animation(SelectMotion.close, value: configuration.isPressed)
    }
}

// MARK: - Previews

struct SelectReactionPill_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: 0) {
            row(.incomingBubble, background: .select.bubbleIncoming)
            row(.outgoingBubble, background: .select.bubbleOwn)
            row(.photo, background: .select.tintGrey)
            row(.timeline, background: .select.bgTimeline)
        }
        .previewLayout(.sizeThatFits)
    }
    
    private static func row(_ placement: SelectReactionPill.Placement, background: Color) -> some View {
        HStack(spacing: Spacing.s8) {
            SelectReactionPill(emoji: "👍", count: 4, placement: placement)
            SelectReactionPill(emoji: "👍", count: 4, isSelected: true, placement: placement)
            SelectReactionPill(emoji: "🔥", count: 12, placement: placement)
        }
        .padding(Spacing.s16)
        .background(background)
    }
}
