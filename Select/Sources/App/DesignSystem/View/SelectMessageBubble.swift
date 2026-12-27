//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A message bubble (Figma `Message bubble`, 2014:32; 1:560, 1:689, dark 1:626): as wide as its content, the reactions and the time in it.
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
    var reactions: [SelectBubbleReaction] = []
    var onReaction: (String) -> Void = { _ in }
    @ViewBuilder let content: Content
    
    var body: some View {
        let placement = placement
        let layout = placement == .beside ? AnyLayout(HStackLayout(alignment: .bottom, spacing: Spacing.s8)) : AnyLayout(VStackLayout(alignment: .leading, spacing: isMedia ? Spacing.s6 : Spacing.s4))
        layout {
            content
                .environment(\.selectTimeSpace, placement == .inline ? timeSpace : nil)
                .font(.select.body)
                .foregroundStyle(direction == .outgoing ? .select.bubbleOwnText : .select.textPrimary)
                // The links.
                .tint(direction == .outgoing ? Color.select.bubbleOwnAccent : Color.select.accent)
            if placement == .below || placement == .beside {
                // The time takes the place of the visible one below, so a short message is at least as wide.
                footer(pillPlacement: direction == .outgoing ? .outgoingBubble : .incomingBubble)
                    .padding(.horizontal, isMedia ? Spacing.s14 : 0)
                    .padding(.top, reactions.isEmpty ? 0 : Spacing.s2)
            }
        }
        .overlay(alignment: .bottomLeading) {
            if placement == .onMedia, !reactions.isEmpty {
                footer(pillPlacement: .photo)
                    .padding(Spacing.s8)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            Group {
                if placement == .onMedia {
                    metaOnMedia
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
        .mask {
            // A text isn't cut while the bubble changes its size.
            if isMedia {
                shape
            } else {
                Rectangle().scale(3)
            }
        }
        .background {
            if direction == .incoming {
                shape.fill(.select.bubbleIncoming)
                    .selectShadow(SelectShadow.small)
            } else {
                shape.fill(.select.bubbleOwn)
            }
        }
        .opacity(status == .sending ? 0.7 : 1)
        .animation(SelectMotion.resize, value: reactions)
    }
    
    /// The reactions have a line of their own, which the time shares.
    private var placement: SelectMessageTimePlacement {
        switch timePlacement {
        case .onMedia: .onMedia
        case _ where !reactions.isEmpty: .below
        // With a larger text there is no room for both in a line.
        case .beside where dynamicTypeSize > .xLarge: .below
        default: timePlacement
        }
    }
    
    private func footer(pillPlacement: SelectReactionPill.Placement) -> some View {
        SelectFlowLayout(spacing: Spacing.s4) {
            ForEach(reactions) { reaction in
                SelectReactionPill(emoji: reaction.key, count: reaction.count, isSelected: reaction.isSelected, placement: pillPlacement) {
                    onReaction(reaction.key)
                }
                .transition(.scale(scale: 0.3).combined(with: .opacity).animation(SelectMotion.reaction))
            }
            Group {
                if pillPlacement == .photo {
                    metaOnMedia
                } else {
                    meta
                }
            }
            .hidden()
        }
    }
    
    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.bubble, style: .continuous)
    }
    
    /// As wide as the time with its mark, in one piece: it goes to the next line as a whole.
    private var timeSpace: String {
        let mark = status == nil ? "" : "000"
        return "\u{00A0}\u{00A0}" + mark + Self.timeText(time, isEdited: isEdited).replacingOccurrences(of: " ", with: "\u{00A0}")
    }
    
    private var metaOnMedia: some View {
        meta
            .padding(.horizontal, Spacing.s8)
            .padding(.vertical, Spacing.s2)
            .background(Color.select.overlayImage.opacity(0.5), in: Capsule(style: .circular))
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
    /// After the last word, or under it when the line is full: the content leaves the place with `SelectTextWithTime`.
    case inline
    /// On its own line.
    case below
    /// After the content, at its last line (Figma 1:6983, the unknown message; the voice message).
    case beside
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

struct SelectBubbleReaction: Identifiable, Equatable {
    let key: String
    let count: Int
    /// The current user reacted with it.
    let isSelected: Bool
    
    var id: String {
        key
    }
}

extension EnvironmentValues {
    /// What the last line of a bubble's text ends with, unseen, to leave the place for the time.
    @Entry var selectTimeSpace: String?
}

/// The last paragraph of a bubble, with the place for the time after it.
struct SelectTextWithTime: View {
    @Environment(\.selectTimeSpace) private var timeSpace
    let text: Text
    
    var body: some View {
        content
            // The time leaves the line when a reaction comes: the text would be seen twice in between.
            .contentTransition(.identity)
    }
    
    private var content: Text {
        if let timeSpace {
            Text("\(text) \(Text(verbatim: timeSpace).font(.select.time).foregroundStyle(.clear))")
        } else {
            text
        }
    }
}

extension SelectMessageBubble where Content == SelectTextWithTime {
    /// A text message.
    init(direction: Direction, text: String, time: String, isEdited: Bool = false, status: SelectMessageStatus? = nil) {
        self.init(direction: direction, time: time, isEdited: isEdited, status: status, timePlacement: .inline) {
            SelectTextWithTime(text: Text(text))
        }
    }
}

/// The author over a bubble in a group: the name in the colour of their avatar and the role (Figma 1:560).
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
                .foregroundStyle(SelectTint.of(name).text)
                .lineLimit(isStacked ? 2 : 1)
            
            if let role {
                SelectRoleBadge(role: role, isOnTimeline: true)
            }
        }
        .padding(.leading, Spacing.s14)
    }
}

// MARK: - Previews

struct SelectMessageBubble_Previews: PreviewProvider, TestablePreview {
    static let text = "Ужин сегодня в 21:00, центр. Ресторан на Тверской, стол на 8, есть 3 места."
    
    static let reactions = [SelectBubbleReaction(key: "👍", count: 2, isSelected: false), SelectBubbleReaction(key: "😍", count: 4, isSelected: true)]
    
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
            SelectMessageBubble(direction: .incoming, time: "12:42", reactions: reactions) { Text("Стол у окна") }
            Group {
                SelectMessageBubble(direction: .outgoing, text: "Пойду, запишите меня", time: "12:44", status: .read)
                SelectMessageBubble(direction: .outgoing, text: text, time: "12:06", isEdited: true, status: .read)
                SelectMessageBubble(direction: .outgoing, text: "Ок", time: "12:45")
                SelectMessageBubble(direction: .outgoing, text: "Можно со мной ещё одного человека?", time: "12:46", status: .failed)
                SelectMessageBubble(direction: .outgoing, text: "Приду к 21:00, спасибо!", time: "12:47", status: .sending)
                SelectMessageBubble(direction: .outgoing, time: "12:40", status: .read, isMedia: true, timePlacement: .onMedia, reactions: reactions) {
                    Color.select.tintGrey
                        .frame(width: 240, height: 120)
                }
                SelectMessageBubble(direction: .outgoing, time: "12:48", status: .read, reactions: reactions) { Text("Приду") }
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .frame(width: 311)
        .padding(Spacing.s16)
        .background(Color.select.bgTimeline)
        .previewLayout(.sizeThatFits)
    }
}
