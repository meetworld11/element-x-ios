//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A group cover or a user photo from Matrix, loaded by its `mxc://` URL; the initials while it loads or without one.
///
/// Rounded as in Figma: `radius/card` for covers, `radius/avatar` for the 56 pt photos of lists, `radius/avatar-small` for the others.
struct SelectRemoteImage: View {
    @Environment(\.displayScale) private var displayScale
    
    let url: URL?
    let name: String
    let mediaProvider: MediaProviderProtocol?
    /// `nil` for a banner as wide as the screen offers.
    let width: CGFloat?
    let height: CGFloat
    var cornerRadius = Radius.avatarSmall
    
    var body: some View {
        Color.select.bgSecondary
            // A filled image is larger than its clip, and would take the taps of its neighbours.
            .overlay { content.allowsHitTesting(false) }
            .frame(width: width, height: height)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .environment(\.shouldAutomaticallyLoadImages, true)
            .accessibilityHidden(true)
    }
    
    @ViewBuilder
    private var content: some View {
        if let url, let mediaProvider {
            LoadableImage(url: url, mediaType: .avatar, size: thumbnailSize, mediaProvider: mediaProvider) { image in
                image.scaledToFill()
            } placeholder: {
                initials
            }
        } else {
            initials
        }
    }
    
    private var initials: some View {
        Text(SelectAvatar.initials(of: name))
            .font(min(width ?? height, height) > 60 ? .select.titleLarge : .select.bodyEmphasis)
            .foregroundStyle(.select.textSecondary)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .padding(Spacing.s4)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
    
    /// In pixels; a banner asks for twice its height, the widest one in the app.
    private var thumbnailSize: CGSize {
        CGSize(width: (width ?? height * 2) * displayScale, height: height * displayScale)
    }
}

extension RoomAvatar {
    /// The room's own photo, or the other person's one in a direct chat.
    var selectURL: URL? {
        switch self {
        case .room(_, _, let avatarURL): avatarURL
        case .heroes(let users) where users.count == 1: users.first?.avatarURL
        default: nil
        }
    }
}

// MARK: - Previews

struct SelectRemoteImage_Previews: PreviewProvider, TestablePreview {
    static let mediaProvider = MediaProviderMock(.init())
    
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            SelectRemoteImage(url: .mockMXCImage, name: "Ужины в центре", mediaProvider: mediaProvider, width: nil, height: 176, cornerRadius: Radius.card)
            SelectRemoteImage(url: nil, name: "Ужины в центре", mediaProvider: mediaProvider, width: nil, height: 176, cornerRadius: Radius.card)
            HStack(spacing: Spacing.s16) {
                SelectRemoteImage(url: .mockMXCAvatar, name: "Ужины в центре", mediaProvider: mediaProvider, width: 88, height: 104, cornerRadius: Radius.card)
                SelectRemoteImage(url: .mockMXCUserAvatar, name: "Анна Смирнова", mediaProvider: mediaProvider, width: 56, height: 56, cornerRadius: Radius.avatar)
                SelectRemoteImage(url: .mockMXCUserAvatar, name: "Анна Смирнова", mediaProvider: mediaProvider, width: 44, height: 44)
                SelectRemoteImage(url: nil, name: "Анна Смирнова", mediaProvider: mediaProvider, width: 44, height: 44)
            }
        }
        .padding(Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
