//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Who the chat is with, in a glass capsule in the middle of the bar: the photo, the name and a line about the group.
struct SelectRoomHeader: View {
    let title: String
    let avatarURL: URL?
    var mediaProvider: MediaProviderProtocol?
    /// The group's city and size.
    var subtitle: String?
    /// The call in progress takes the subtitle's place.
    var hasOngoingCall = false
    /// Direct chats say that they are encrypted.
    var isDirect = false
    
    var body: some View {
        HStack(spacing: Spacing.s8) {
            // Round for groups too, to follow the end of the capsule.
            SelectRemoteImage(url: avatarURL, name: title, mediaProvider: mediaProvider, width: 36, height: 36)
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.select.bodySecondaryEmphasis)
                    .foregroundStyle(.select.textPrimary)
                    .lineLimit(1)
                if hasOngoingCall {
                    ongoingCall
                } else if let subtitle = isDirect ? SL10n.a11ySelectEncrypted : subtitle {
                    Text(subtitle)
                        .font(.select.time)
                        .foregroundStyle(.select.textSecondary)
                        .lineLimit(1)
                }
            }
        }
        .padding(.leading, Spacing.s4)
        .padding(.trailing, Spacing.s16)
        .frame(height: 44)
        // As tall as the bar, whatever the text size.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .contentShape(Capsule(style: .circular))
        .selectGlass(isInteractive: true)
    }
    
    private var ongoingCall: some View {
        HStack(spacing: Spacing.s6) {
            Circle()
                .fill(.select.accent)
                .frame(width: 8, height: 8)
                .background {
                    Circle()
                        .fill(Color.select.accent.opacity(0.28))
                        .frame(width: 12, height: 12)
                }
            Text(SL10n.screenSelectRoomOngoingCallTitle)
                .font(.select.time)
                .foregroundStyle(.select.accent)
                .lineLimit(1)
        }
    }
}

// MARK: - Previews

struct SelectRoomHeader_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(alignment: .leading, spacing: Spacing.s16) {
            SelectRoomHeader(title: "Ужины в центре", avatarURL: nil, subtitle: "Москва · 1 548 участников")
            SelectRoomHeader(title: "Ужины в центре", avatarURL: nil, subtitle: "Москва · 1 548 участников", hasOngoingCall: true)
            SelectRoomHeader(title: "Анна Смирнова", avatarURL: nil, isDirect: true)
            SelectRoomHeader(title: "Очень длинное название группы, которое не помещается в строку", avatarURL: nil, subtitle: "Санкт-Петербург · 1 участник")
        }
        .padding(Spacing.s16)
        .background(Color.select.bgCard)
        .previewLayout(.sizeThatFits)
    }
}
