//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The button back to the newest message, with the number of those that arrived meanwhile (Figma «Личный чат: новые сообщения и печатает» 1:6405).
struct SelectScrollToBottomButton: View {
    let newMessagesCount: Int
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            SelectIconView(.arrowUpBold, size: 20)
                .rotationEffect(.degrees(180))
                .foregroundStyle(.select.accent)
                .padding(Spacing.s8)
                .frame(minWidth: 44, minHeight: 44)
                .selectGlass(in: Circle(), isInteractive: true)
                .overlay(alignment: .topTrailing) {
                    if newMessagesCount > 0 {
                        badge
                            .transition(.selectPop)
                    }
                }
                .selectAnimation(newMessagesCount)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(SL10n.a11ySelectScrollToBottom)
        .accessibilityValue(newMessagesCount > 0 ? SL10n.a11ySelectNewMessages(newMessagesCount) : "")
        .accessibilityIdentifier(A11yIdentifiers.roomScreen.scrollToBottom)
    }
    
    private var badge: some View {
        Text(newMessagesCount > 99 ? "99+" : "\(newMessagesCount)")
            .font(.select.captionEmphasis)
            .foregroundStyle(.select.textOnAccent)
            .padding(.horizontal, Spacing.s4)
            .frame(minWidth: 20, minHeight: 20)
            .background(.select.accent, in: Capsule(style: .circular))
            .fixedSize()
            // The button keeps its size, so a larger number would cover the arrow; VoiceOver reads it as the value.
            .dynamicTypeSize(...DynamicTypeSize.large)
            // «99+» is wide enough to reach the arrow, so it sits higher.
            .offset(x: Spacing.s4, y: newMessagesCount > 99 ? -Spacing.s10 : -Spacing.s4)
    }
}

// MARK: - Previews

struct SelectScrollToBottomButton_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        HStack(spacing: Spacing.s24) {
            SelectScrollToBottomButton(newMessagesCount: 0) { }
            SelectScrollToBottomButton(newMessagesCount: 3) { }
            SelectScrollToBottomButton(newMessagesCount: 150) { }
        }
        .padding(Spacing.s24)
        .background(Color.select.bgTimeline)
        .previewLayout(.sizeThatFits)
    }
}
