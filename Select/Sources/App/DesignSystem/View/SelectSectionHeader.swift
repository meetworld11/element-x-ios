//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The caption above a group of rows (Figma `Section header`, 2012:42).
struct SelectSectionHeader: View {
    let title: String
    
    var body: some View {
        Text(title)
            .font(.select.caption)
            .foregroundStyle(.select.textSecondary)
            .padding(.leading, Spacing.s4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Previews

struct SelectSectionHeader_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        SelectSectionHeader(title: "Кто может писать мне лично")
            .padding(Spacing.s16)
            .background(Color.select.bgScreen)
            .previewLayout(.sizeThatFits)
    }
}
