//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A chat list row (Figma `Chat row`, 2015:44): 76 pt high with a 48 pt avatar.
///
/// Unread rows show the time in the accent and a counter; pinned rows a pin; muted rows a crossed bell.
struct SelectChatRow: View {
    let name: String
    var avatar: Image?
    let lastMessage: String
    let time: String
    var unreadCount = 0
    var isPinned = false
    var isMuted = false
    
    var body: some View {
        HStack(spacing: Spacing.s12) {
            SelectAvatar(name: name, image: avatar, size: .chatList)
            
            VStack(alignment: .leading, spacing: Spacing.s4) {
                HStack(spacing: Spacing.s8) {
                    Text(name)
                        .font(.select.bodyEmphasis)
                        .foregroundStyle(.select.textPrimary)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(time)
                        .font(.select.caption)
                        .foregroundStyle(unreadCount > 0 ? .select.accent : .select.textSecondary)
                }
                
                HStack(spacing: Spacing.s8) {
                    Text(lastMessage)
                        .font(.select.bodySecondary)
                        .foregroundStyle(.select.textSecondary)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    
                    if isPinned {
                        SelectIconView(.pushPin, size: 16, relativeTo: .subheadline)
                            .foregroundStyle(.select.textSecondary)
                            .accessibilityLabel(SL10n.a11yPinned)
                            .accessibilityHidden(false)
                    }
                    if isMuted {
                        SelectIconView(.bellSlash, size: 16, relativeTo: .subheadline)
                            .foregroundStyle(.select.textSecondary)
                            .accessibilityLabel(SL10n.a11yMuted)
                            .accessibilityHidden(false)
                    }
                    if unreadCount > 0 {
                        SelectCounter(count: unreadCount)
                    }
                }
            }
        }
        .padding(.horizontal, Spacing.s16)
        .frame(minHeight: 76)
        .background(Color.select.bgScreen)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Previews

struct SelectChatRow_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: 0) {
            SelectChatRow(name: "Анна Смирнова", lastMessage: "Договорились, буду в 19:30", time: "12:20")
            SelectChatRow(name: "Анна Смирнова", lastMessage: "Договорились, буду в 19:30", time: "12:20", unreadCount: 3)
            SelectChatRow(name: "Анна Смирнова", lastMessage: "Договорились, буду в 19:30", time: "12:20", isPinned: true)
            SelectChatRow(name: "Анна Смирнова", lastMessage: "Договорились, буду в 19:30", time: "12:20", isMuted: true)
            SelectChatRow(name: "Москва — книжный клуб",
                          lastMessage: "Ольга: очень длинное последнее сообщение, которое не помещается в одну строку",
                          time: "вчера", unreadCount: 128, isPinned: true, isMuted: true)
        }
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
