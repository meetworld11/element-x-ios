//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A user avatar or group cover (Figma `Avatar`, 2010:9) with the photo or the initials: a circle for a person, a rounded square for a group.
struct SelectAvatar: View {
    /// The Figma sizes, named after where each one is used.
    enum Size: CGFloat, CaseIterable {
        /// A reply preview in the timeline.
        case reply = 32
        /// The chat header.
        case header = 40
        /// Rows of member and search lists.
        case list = 44
        /// The users of the platform (1:1311).
        case userList = 48
        /// The chat list.
        case chatList = 56
        /// The settings header.
        case settings = 64
        /// The profile header.
        case profile = 112
    }
    
    let name: String
    var image: Image?
    let size: Size
    var isGroup = false
    
    var body: some View {
        ZStack {
            SelectTint.of(name).subtle
            
            if let image {
                image
                    .resizable()
                    .scaledToFill()
            } else {
                Text(Self.initials(of: name))
                    .font(initialsFont)
                    .foregroundStyle(SelectTint.of(name).text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(Spacing.s4)
            }
        }
        .frame(width: size.rawValue, height: size.rawValue)
        .clipShape(Self.shape(side: size.rawValue, isGroup: isGroup))
        .accessibilityHidden(true)
    }
    
    static func shape(side: CGFloat, isGroup: Bool) -> RoundedRectangle {
        RoundedRectangle(cornerRadius: isGroup ? side * 0.3 : side / 2, style: isGroup ? .continuous : .circular)
    }
    
    /// The first letters of the first two words: «Анна Петрова» → «АП». Someone without a name has the start of their user ID:
    /// «@anna:select.test» → «A».
    static func initials(of name: String, maxCount: Int = 2) -> String {
        let name = name.hasPrefix("@") ? name.dropFirst().prefix { $0 != ":" } : name[...]
        let words = name.split(separator: " ")
        let letters = words.compactMap(\.first).filter(\.isLetter)
        return String(letters.isEmpty ? Array(words.compactMap(\.first).prefix(1)) : Array(letters.prefix(maxCount))).uppercased()
    }
    
    private var initialsFont: Font {
        switch size {
        case .reply: .select.captionEmphasis
        case .header, .list, .userList, .chatList: .select.bodyEmphasis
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
