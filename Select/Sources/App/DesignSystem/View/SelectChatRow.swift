//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A chat list row (Figma `Chat row`, 2015:44; 1:191, pinned 1:5060, dark 1:332) with a 56 pt avatar.
///
/// Unread rows show the time in the accent and a counter; pinned rows a pin; muted rows a crossed bell; groups their type.
struct SelectChatRow<Avatar: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let name: String
    let lastMessage: String
    let time: String
    var unreadCount = 0
    var isPinned = false
    var isMuted = false
    /// `nil` for a direct chat.
    var groupType: SelectChatGroupType?
    /// The last message is the user's own, and it's read.
    var isRead = false
    /// The line under the row; the last one goes without it.
    var showsDivider = true
    /// The search query, marked in the name (1:4643).
    var highlight: String?
    /// Fills the 56 pt square it's offered.
    @ViewBuilder var avatar: Avatar
    
    var body: some View {
        HStack(spacing: Spacing.s12) {
            avatar
                .frame(width: SelectAvatar.Size.chatList.rawValue, height: SelectAvatar.Size.chatList.rawValue)
                .clipShape(RoundedRectangle(cornerRadius: Radius.avatar, style: .continuous))
            
            texts
                .padding(.vertical, Spacing.s4)
                .overlay(alignment: .bottom) {
                    if showsDivider {
                        Rectangle()
                            .fill(.select.borderDivider)
                            .frame(height: 1)
                    }
                }
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s10)
        .background(Color.select.bgScreen)
        .accessibilityElement(children: .combine)
    }
    
    @ViewBuilder
    private var texts: some View {
        if dynamicTypeSize.isAccessibilitySize {
            // The name keeps the whole width; the time and the marks go under the message.
            VStack(alignment: .leading, spacing: Spacing.s4) {
                nameText
                if !lastMessage.isEmpty {
                    message
                }
                HStack(spacing: Spacing.s8) {
                    timeLabel
                    marks
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                HStack(spacing: Spacing.s8) {
                    nameText
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    timeLabel
                }
                if !lastMessage.isEmpty || isMuted || unreadCount > 0 {
                    HStack(spacing: Spacing.s8) {
                        message
                            .frame(maxWidth: .infinity, alignment: .leading)
                        marks
                    }
                }
            }
            // The rows are 79 pt high with a counter, without it and without a message.
            .frame(minHeight: 51)
        }
    }
    
    private var nameText: some View {
        SelectHighlightedText(text: name, highlight: highlight)
            .font(.select.bodyEmphasis)
            .foregroundStyle(.select.textPrimary)
    }
    
    /// New messages of a muted chat don't stand out (1:4341).
    private var hasNews: Bool {
        unreadCount > 0 && !isMuted
    }
    
    private var timeLabel: some View {
        HStack(spacing: Spacing.s4) {
            if isPinned {
                SelectIconView(.pushPinFill, size: 14, relativeTo: .footnote, accessibilityLabel: SL10n.a11yPinned)
                    .foregroundStyle(.select.accent)
            }
            Text(time)
                .font(hasNews ? .select.captionMedium : .select.caption)
                .foregroundStyle(hasNews ? .select.accent : .select.textSecondary)
        }
    }
    
    private var message: some View {
        HStack(spacing: Spacing.s4) {
            switch groupType {
            case .open:
                SelectIconView(.globeHemisphereWest, size: 14, relativeTo: .subheadline, accessibilityLabel: SL10n.screenSelectGroupKindOpen)
                    .foregroundStyle(.select.textSecondary)
            case .closed:
                SelectIconView(.lockSimple, size: 14, relativeTo: .subheadline, accessibilityLabel: SL10n.screenSelectGroupKindClosedTitle)
                    .foregroundStyle(.select.accent)
            case nil:
                EmptyView()
            }
            if isRead {
                SelectIconView(.checksBold, size: 16, relativeTo: .subheadline, accessibilityLabel: SL10n.a11yRead)
                    .foregroundStyle(.select.accent)
            }
            Text(lastMessage)
                .font(.select.bodySecondary)
                .foregroundStyle(.select.textSecondary)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? 2 : 1)
        }
    }
    
    @ViewBuilder
    private var marks: some View {
        if isMuted {
            SelectIconView(.bellSlash, size: 16, relativeTo: .subheadline, accessibilityLabel: SL10n.a11yMuted)
                .foregroundStyle(.select.textSecondary)
        }
        if unreadCount > 0 {
            SelectCounter(count: unreadCount, isMuted: isMuted)
        }
    }
}

/// The type of a group in the chat list.
enum SelectChatGroupType {
    /// Anyone can join.
    case open
    /// Joined by a request.
    case closed
}

extension SelectChatRow where Avatar == SelectAvatar {
    /// A row with the Select avatar: the image or the initials.
    init(name: String, avatar: Image? = nil, lastMessage: String, time: String, unreadCount: Int = 0, isPinned: Bool = false, isMuted: Bool = false,
         groupType: SelectChatGroupType? = nil, isRead: Bool = false, showsDivider: Bool = true) {
        self.init(name: name, lastMessage: lastMessage, time: time, unreadCount: unreadCount, isPinned: isPinned, isMuted: isMuted,
                  groupType: groupType, isRead: isRead, showsDivider: showsDivider) {
            SelectAvatar(name: name, image: avatar, size: .chatList)
        }
    }
}

// MARK: - Previews

struct SelectChatRow_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: 0) {
            SelectChatRow(name: "Москва — общий чат", lastMessage: "Ольга: Ужин сегодня в 21:00, центр", time: "12:41", unreadCount: 3, isPinned: true, groupType: .open)
            SelectChatRow(name: "Анна Смирнова", lastMessage: "Договорились, буду в 19:30", time: "12:20", isRead: true)
            SelectChatRow(name: "Санкт-Петербург — выходные", lastMessage: "Маша: Кто в субботу на Фонтанке?", time: "Пн", groupType: .closed)
            SelectChatRow(name: "Ольга Соколова", lastMessage: "Спасибо за рекомендацию ресторана", time: "Пн", isMuted: true)
            SelectChatRow(name: "Москва — книжный клуб",
                          lastMessage: "Ольга: очень длинное последнее сообщение, которое не помещается в одну строку",
                          time: "Вчера", unreadCount: 128, isPinned: true, isMuted: true, groupType: .closed, showsDivider: false)
        }
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
