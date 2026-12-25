//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A message bubble (Figma `Message bubble`, 2014:32; 1:560, 1:689, dark 1:626): as wide as its content, with the small corner for a tail.
///
/// The width limit is the caller's, see `SelectTimelineMessage`. The content is generic, so the fallback bubble
/// for undrawn message types reuses it.
struct SelectMessageBubble<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    enum Direction {
        case incoming
        case outgoing
    }
    
    let direction: Direction
    let time: String
    var isEdited = false
    var status: SelectMessageStatus?
    /// Photos and videos reach the edges of the bubble; the content pads its texts itself.
    var isMedia = false
    var timePlacement = SelectMessageTimePlacement.below
    /// When the content already tells the time and the status to VoiceOver.
    var isTimeAccessibilityHidden = false
    @ViewBuilder let content: Content
    
    var body: some View {
        // With a larger text there is no room for both in a line.
        let placement = dynamicTypeSize > .xLarge && timePlacement != .onMedia ? .below : timePlacement
        let layout = placement == .beside ? AnyLayout(HStackLayout(alignment: .bottom, spacing: Spacing.s8)) : AnyLayout(VStackLayout(alignment: .leading, spacing: isMedia ? Spacing.s6 : Spacing.s4))
        layout {
            content
                .font(.select.body)
                .foregroundStyle(direction == .outgoing ? .select.bubbleOwnText : .select.textPrimary)
                // The links.
                .tint(direction == .outgoing ? Color.select.bubbleOwnAccent : Color.select.accent)
            if placement == .below || placement == .beside {
                // Takes the place of the visible one below, so a short message is at least as wide.
                meta
                    .hidden()
                    .padding(.horizontal, isMedia ? Spacing.s14 : 0)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            Group {
                if placement == .onMedia {
                    meta
                        .padding(.horizontal, Spacing.s8)
                        .padding(.vertical, Spacing.s2)
                        .background(Color.select.overlayImage.opacity(0.5), in: Capsule(style: .circular))
                        .padding(Spacing.s8)
                } else {
                    meta
                        .padding(.horizontal, isMedia ? Spacing.s14 : 0)
                }
            }
            .accessibilityHidden(true, isEnabled: isTimeAccessibilityHidden)
        }
        .padding(.horizontal, isMedia ? 0 : Spacing.s14)
        .padding(.top, isMedia ? 0 : Spacing.s8)
        .padding(.bottom, placement == .onMedia ? 0 : Spacing.s8)
        .clipShape(isMedia ? AnyShape(shape) : AnyShape(Rectangle()))
        .background {
            if direction == .incoming {
                shape.fill(.select.bubbleIncoming)
                    .selectShadow(SelectShadow.small)
            } else {
                shape.fill(.select.bubbleOwn)
            }
        }
        .opacity(status == .sending ? 0.7 : 1)
    }
    
    private var shape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(cornerRadii: .init(topLeading: Radius.bubble,
                                                  bottomLeading: direction == .incoming ? Radius.bubbleTail : Radius.bubble,
                                                  bottomTrailing: direction == .outgoing ? Radius.bubbleTail : Radius.bubble,
                                                  topTrailing: Radius.bubble),
                               style: .continuous)
    }
    
    private var metaColor: Color {
        if timePlacement == .onMedia {
            .select.textOnImage
        } else if status == .failed {
            direction == .outgoing ? .select.bubbleOwnDanger : .select.danger
        } else {
            direction == .outgoing ? .select.bubbleOwnSecondary : .select.textSecondary
        }
    }
    
    /// The time, with the mark of an edited message.
    static func timeText(_ time: String, isEdited: Bool) -> String {
        isEdited ? SL10n.commonEditedTime(time) : time
    }
    
    private var meta: some View {
        HStack(spacing: Spacing.s4) {
            Text(Self.timeText(time, isEdited: isEdited))
                .font(.select.time)
                .foregroundStyle(metaColor)
            
            switch status {
            case .sending:
                SelectIconView(.clock, size: 16, relativeTo: .caption, accessibilityLabel: SelectMessageStatus.sending.accessibilityLabel)
                    .foregroundStyle(metaColor)
            case .read:
                SelectIconView(.checksBold, size: 16, relativeTo: .caption, accessibilityLabel: SelectMessageStatus.read.accessibilityLabel)
                    .foregroundStyle(metaColor)
            case .failed:
                // «Не отправлено» under the bubble says it.
                SelectIconView(.warningCircleFill, size: 16, relativeTo: .caption)
                    .foregroundStyle(metaColor)
            case nil:
                EmptyView()
            }
        }
    }
}

enum SelectMessageTimePlacement {
    /// On its own line.
    case below
    /// After the content, at its last line (Figma 1:6983, the unknown message).
    case beside
    /// In the last line of the content, which leaves the place for it (Figma 1:6625, the voice message).
    case over
    /// On the photo.
    case onMedia
}

/// The mark after the time of an outgoing message (Figma 1:6316).
enum SelectMessageStatus {
    case sending
    case read
    case failed
    
    /// `nil` for a failed one: «Не отправлено» under the message says it.
    var accessibilityLabel: String? {
        switch self {
        case .sending: SL10n.a11ySelectSending
        case .read: SL10n.a11yRead
        case .failed: nil
        }
    }
}

extension SelectMessageBubble where Content == Text {
    /// A text message.
    init(direction: Direction, text: String, time: String, isEdited: Bool = false, status: SelectMessageStatus? = nil) {
        self.init(direction: direction, time: time, isEdited: isEdited, status: status) {
            Text(text)
        }
    }
}

/// The author over a bubble in a group: the name and the role (Figma 1:560).
struct SelectMessageSender: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let name: String
    var role: SelectRoleBadge.Role?
    
    var body: some View {
        // At accessibility sizes the badge would leave no room for the name.
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout = isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s4)) : AnyLayout(HStackLayout(spacing: Spacing.s6))
        layout {
            Text(name)
                .font(.select.captionEmphasis)
                .foregroundStyle(.select.accent)
                .lineLimit(isStacked ? 2 : 1)
            
            if let role {
                SelectRoleBadge(role: role)
            }
        }
        .padding(.leading, Spacing.s4)
    }
}

// MARK: - Previews

struct SelectMessageBubble_Previews: PreviewProvider, TestablePreview {
    static let text = "Ужин сегодня в 21:00, центр. Ресторан на Тверской, стол на 8, есть 3 места."
    
    static var previews: some View {
        VStack(alignment: .leading, spacing: Spacing.s12) {
            VStack(alignment: .leading, spacing: Spacing.s4) {
                SelectMessageSender(name: "Ольга Соколова", role: .admin)
                SelectMessageBubble(direction: .incoming, text: text, time: "12:38")
            }
            VStack(alignment: .leading, spacing: Spacing.s4) {
                SelectMessageSender(name: "Игорь Лебедев", role: .moderator)
                SelectMessageBubble(direction: .incoming, text: "Записываю, стол на шестерых можно?", time: "12:40", isEdited: true)
            }
            SelectMessageBubble(direction: .incoming, text: "Ок", time: "12:41")
            Group {
                SelectMessageBubble(direction: .outgoing, text: "Пойду, запишите меня", time: "12:44", status: .read)
                SelectMessageBubble(direction: .outgoing, text: text, time: "12:06", isEdited: true, status: .read)
                SelectMessageBubble(direction: .outgoing, text: "Ок", time: "12:45")
                SelectMessageBubble(direction: .outgoing, text: "Можно со мной ещё одного человека?", time: "12:46", status: .failed)
                SelectMessageBubble(direction: .outgoing, text: "Приду к 21:00, спасибо!", time: "12:47", status: .sending)
                SelectMessageBubble(direction: .outgoing, time: "12:40", status: .read, isMedia: true) {
                    Color.select.bgInput
                        .frame(width: 240, height: 120)
                        .clipShape(RoundedRectangle(cornerRadius: Radius.inputCompact, style: .continuous))
                }
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .frame(width: 311)
        .padding(Spacing.s16)
        .background(Color.select.bgTimeline)
        .previewLayout(.sizeThatFits)
    }
}
