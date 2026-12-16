//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A user avatar or group cover (Figma `Avatar`, 2010:9): a rounded square with the photo or the initials.
struct SelectAvatar: View {
    /// The Figma sizes, named after where each one is used.
    enum Size: CGFloat, CaseIterable {
        /// A reply preview in the timeline.
        case reply = 32
        /// Rows of member and search lists.
        case list = 44
        /// The chat list.
        case chatList = 48
        /// The settings header.
        case settings = 64
        /// The profile header.
        case profile = 112
    }
    
    let name: String
    var image: Image?
    let size: Size
    
    var body: some View {
        ZStack {
            Color.select.bgSecondary
            
            if let image {
                image
                    .resizable()
                    .scaledToFill()
            } else {
                Text(Self.initials(of: name))
                    .font(initialsFont)
                    .foregroundStyle(.select.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(Spacing.s4)
            }
        }
        .frame(width: size.rawValue, height: size.rawValue)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .accessibilityHidden(true)
    }
    
    /// About 36 % of the side, as in Figma: `radius/avatar` belongs to the 44 pt list avatar.
    private var cornerRadius: CGFloat {
        size.rawValue * Radius.avatar / Size.list.rawValue
    }
    
    /// The first letters of the first two words: «Анна Петрова» → «АП».
    static func initials(of name: String) -> String {
        String(name.split(separator: " ").compactMap(\.first).filter(\.isLetter).prefix(2)).uppercased()
    }
    
    private var initialsFont: Font {
        switch size {
        case .reply: .select.captionEmphasis
        case .list, .chatList: .select.bodyEmphasis
        case .settings: .select.titleSection
        case .profile: .select.titleLarge
        }
    }
}

// MARK: - Previews

struct SelectAvatar_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        avatars(image: nil)
            .previewDisplayName("Initials")
        avatars(image: Image(systemName: "photo.fill"))
            .previewDisplayName("Image")
    }
    
    static func avatars(image: Image?) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s16) {
            HStack(alignment: .top, spacing: Spacing.s16) {
                ForEach(SelectAvatar.Size.allCases.filter { $0 != .profile }, id: \.self) { size in
                    SelectAvatar(name: "Анна Петрова", image: image, size: size)
                }
            }
            SelectAvatar(name: "Анна Петрова", image: image, size: .profile)
        }
        .padding(Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
