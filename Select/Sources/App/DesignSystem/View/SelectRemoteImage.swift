//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A group cover or a user photo from Matrix, loaded by its `mxc://` URL; the initials while it loads or without one.
///
/// A circle for a person, a rounded square for a group; `cornerRadius` is for the banners.
struct SelectRemoteImage: View {
    @Environment(\.displayScale) private var displayScale
    
    let url: URL?
    let name: String
    let mediaProvider: MediaProviderProtocol?
    /// `nil` for a banner as wide as the screen offers.
    let width: CGFloat?
    let height: CGFloat
    var isGroup = false
    var cornerRadius: CGFloat?
    
    var body: some View {
        SelectTint.of(name).subtle
            // A filled image is larger than its clip, and would take the taps of its neighbours.
            .overlay { content.allowsHitTesting(false) }
            .frame(width: width, height: height)
            .clipShape(shape)
            .environment(\.shouldAutomaticallyLoadImages, true)
            .accessibilityHidden(true)
    }
    
    private var shape: RoundedRectangle {
        cornerRadius.map { RoundedRectangle(cornerRadius: $0, style: .continuous) } ?? SelectAvatar.shape(side: side, isGroup: isGroup)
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
        Text(SelectAvatar.initials(of: name, maxCount: side < 32 ? 1 : 2))
            .font(initialsFont)
            .foregroundStyle(SelectTint.of(name).text)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .padding(side < 32 ? 0 : Spacing.s4)
            // The picture keeps its size, so the letters of a small one can't grow.
            .dynamicTypeSize(...(side > 32 ? DynamicTypeSize.xxxLarge : .large))
    }
    
    private var initialsFont: Font {
        switch side {
        case ..<32: .select.time
        case ...32: .select.captionEmphasis
        case ...60: .select.bodyEmphasis
        default: .select.titleLarge
        }
    }
    
    private var side: CGFloat {
        min(width ?? height, height)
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
                SelectRemoteImage(url: .mockMXCAvatar, name: "Ужины в центре", mediaProvider: mediaProvider, width: 76, height: 76, isGroup: true)
                SelectRemoteImage(url: .mockMXCUserAvatar, name: "Анна Смирнова", mediaProvider: mediaProvider, width: 56, height: 56)
                SelectRemoteImage(url: .mockMXCUserAvatar, name: "Анна Смирнова", mediaProvider: mediaProvider, width: 44, height: 44)
                SelectRemoteImage(url: nil, name: "Анна Смирнова", mediaProvider: mediaProvider, width: 44, height: 44)
                SelectRemoteImage(url: nil, name: "Анна Смирнова", mediaProvider: mediaProvider, width: 32, height: 32)
                SelectRemoteImage(url: nil, name: "@anna:select.test", mediaProvider: mediaProvider, width: 24, height: 24)
            }
        }
        .padding(Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
