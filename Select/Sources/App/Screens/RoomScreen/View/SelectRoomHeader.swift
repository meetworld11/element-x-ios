//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Who the chat is with, next to the back button (Figma 1:560, 1:689): the photo, the name and a line about the group.
struct SelectRoomHeader: View {
    let title: String
    let avatarURL: URL?
    var mediaProvider: MediaProviderProtocol?
    /// The group's city and size.
    var subtitle: String?
    /// The call in progress takes the subtitle's place.
    var hasOngoingCall = false
    /// Direct chats show a lock after the name.
    var isDirect = false
    
    var body: some View {
        HStack(spacing: Spacing.s8) {
            SelectRemoteImage(url: avatarURL, name: title, mediaProvider: mediaProvider, width: 40, height: 40)
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: Spacing.s6) {
                    Text(title)
                        .font(.select.bodyEmphasis)
                        .foregroundStyle(.select.textPrimary)
                        .lineLimit(1)
                    if isDirect {
                        SelectIconView(.lockSimpleFill, size: 16, accessibilityLabel: SL10n.a11ySelectEncrypted)
                            .foregroundStyle(.select.accent)
                    }
                }
                if hasOngoingCall {
                    ongoingCall
                } else if let subtitle {
                    Text(subtitle)
                        .font(.select.caption)
                        .foregroundStyle(.select.textSecondary)
                        .lineLimit(1)
                }
            }
        }
        .contentShape(Rectangle())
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
                .font(.select.captionMedium)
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
