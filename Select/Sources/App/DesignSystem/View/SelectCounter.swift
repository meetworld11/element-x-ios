//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The unread and join request counter (Figma `Counter`, 2010:10).
struct SelectCounter: View {
    let count: Int
    
    var body: some View {
        Text(count > 99 ? "99+" : "\(count)")
            .font(.select.captionEmphasis)
            .foregroundStyle(.select.textOnBadge)
            .padding(.horizontal, Spacing.s4)
            .frame(minWidth: 20, minHeight: 20)
            .background(.select.badgeAdmin, in: Capsule(style: .circular))
            .fixedSize()
    }
}

// MARK: - Previews

struct SelectCounter_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        HStack(spacing: Spacing.s12) {
            SelectCounter(count: 3)
            SelectCounter(count: 12)
            SelectCounter(count: 150)
        }
        .padding(Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
