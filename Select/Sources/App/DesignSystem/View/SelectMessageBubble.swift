//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A message bubble (Figma `Message bubble`, 2014:32): up to 280 pt wide, the tail is the 4 pt corner.
///
/// Incoming bubbles in groups show the sender with their role; outgoing ones show the read mark.
/// The content is generic, so the fallback bubble for undrawn message types reuses it.
struct SelectMessageBubble<Content: View>: View {
    enum Direction {
        case incoming
        case outgoing
    }
    
    struct Sender {
        let name: String
        var role: SelectRoleBadge.Role?
    }
    
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let direction: Direction
    var sender: Sender?
    let time: String
    var isEdited = false
    var isRead = false
    @ViewBuilder let content: Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            if direction == .incoming, let sender {
                senderView(sender)
            }
            
            content
                .font(.select.body)
                .foregroundStyle(.select.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            meta
        }
        .padding(.horizontal, Spacing.s12)
        .padding(.vertical, Spacing.s8)
        .frame(maxWidth: 280, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
        .background(direction == .outgoing ? Color.select.bubbleOwn : Color.select.bubbleIncoming, in: shape)
    }
    
    private var shape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(cornerRadii: .init(topLeading: Radius.bubble,
                                                  bottomLeading: direction == .incoming ? Radius.bubbleTail : Radius.bubble,
                                                  bottomTrailing: direction == .outgoing ? Radius.bubbleTail : Radius.bubble,
                                                  topTrailing: Radius.bubble),
                               style: .continuous)
    }
    
    private func senderView(_ sender: Sender) -> some View {
        // At accessibility sizes the badge would leave no room for the name.
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout = isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s4)) : AnyLayout(HStackLayout(spacing: Spacing.s4))
        return layout {
            Text(sender.name)
                .font(.select.captionEmphasis)
                .foregroundStyle(.select.accent)
                .lineLimit(isStacked ? 2 : 1)
            
            if let role = sender.role {
                SelectRoleBadge(role: role)
            }
        }
    }
    
    private var meta: some View {
        HStack(spacing: Spacing.s4) {
            Text(isEdited ? SL10n.commonEditedTime(time) : time)
                .font(.select.caption)
                .foregroundStyle(.select.textSecondary)
            
            if direction == .outgoing, isRead {
                SelectIconView(.checks, size: 16, relativeTo: .footnote, accessibilityLabel: SL10n.a11yRead)
                    .foregroundStyle(.select.accent)
            }
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
    }
}

extension SelectMessageBubble where Content == Text {
    /// A text message.
    init(direction: Direction, sender: Sender? = nil, text: String, time: String, isEdited: Bool = false, isRead: Bool = false) {
        self.init(direction: direction, sender: sender, time: time, isEdited: isEdited, isRead: isRead) {
            Text(text)
        }
    }
}

// MARK: - Previews

struct SelectMessageBubble_Previews: PreviewProvider, TestablePreview {
    static let text = "Ужин сегодня в 21:00, центр. Ресторан на Тверской, есть 3 места."
    static let sender = SelectMessageBubble<Text>.Sender(name: "Ольга Соколова", role: .admin)
    
    static var previews: some View {
        VStack(spacing: Spacing.s12) {
            SelectMessageBubble(direction: .incoming, sender: sender, text: text, time: "12:38")
                .frame(maxWidth: .infinity, alignment: .leading)
            SelectMessageBubble(direction: .incoming, sender: sender, text: text, time: "12:06", isEdited: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            SelectMessageBubble(direction: .incoming, text: "Без имени в личном чате", time: "12:40")
                .frame(maxWidth: .infinity, alignment: .leading)
            SelectMessageBubble(direction: .outgoing, text: text, time: "12:38", isRead: true)
                .frame(maxWidth: .infinity, alignment: .trailing)
            SelectMessageBubble(direction: .outgoing, text: text, time: "12:06", isEdited: true, isRead: true)
                .frame(maxWidth: .infinity, alignment: .trailing)
            SelectMessageBubble(direction: .outgoing, text: "Ок", time: "12:41")
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(Spacing.s16)
        .background(Color.select.bgTimeline)
        .previewLayout(.sizeThatFits)
    }
}
