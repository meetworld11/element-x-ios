//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The unread and join request counter (Figma `Counter`, 2010:10; 1:191). Zero is grey (1:3466).
struct SelectCounter: View {
    let count: Int
    /// Beside a section's title (1:1135).
    var isLarge = false
    /// A muted chat's (1:4341).
    var isMuted = false
    
    var body: some View {
        Text(count > 99 ? "99+" : "\(count)")
            .font(.select.captionEmphasis)
            .foregroundStyle(isQuiet ? .select.textSecondary : .select.textOnBadge)
            .padding(.horizontal, isLarge ? Spacing.s8 : Spacing.s6)
            .frame(minWidth: isLarge ? 24 : 22, minHeight: isLarge ? 24 : 22)
            .background(isQuiet ? Color.select.bgSecondary : Color.select.badgeAdmin, in: Capsule(style: .circular))
            .fixedSize()
    }
    
    private var isQuiet: Bool {
        count == 0 || isMuted
    }
}

// MARK: - Previews

struct SelectCounter_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        HStack(spacing: Spacing.s12) {
            SelectCounter(count: 3)
            SelectCounter(count: 12)
            SelectCounter(count: 150)
            SelectCounter(count: 3, isLarge: true)
            SelectCounter(count: 0, isLarge: true)
            SelectCounter(count: 3, isMuted: true)
        }
        .padding(Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
