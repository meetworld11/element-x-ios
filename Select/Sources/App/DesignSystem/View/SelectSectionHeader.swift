//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The caption above a group of rows (Figma `Section header`, 2012:42).
struct SelectSectionHeader: View {
    enum Style: CaseIterable {
        case caption
        /// The groups of filters (Figma «Пользователи: фильтры» 1:3906).
        case captionEmphasis
        /// The sections of a list without cards (Figma «Новый чат» 1:2916).
        case title
    }
    
    let title: String
    var style = Style.caption
    /// Zero in a list without cards (Figma 1:5060, 1:2916).
    var leadingPadding: CGFloat = Spacing.s16
    
    var body: some View {
        Text(title)
            .font(font)
            .foregroundStyle(style == .title ? .select.textPrimary : .select.textSecondary)
            .padding(.leading, leadingPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
    
    private var font: Font {
        switch style {
        case .caption: .select.bodySecondaryEmphasis
        case .captionEmphasis: .select.captionEmphasis
        case .title: .select.bodyEmphasis
        }
    }
}

// MARK: - Previews

struct SelectSectionHeader_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            ForEach(SelectSectionHeader.Style.allCases, id: \.self) { style in
                SelectSectionHeader(title: "Кто может писать мне лично", style: style)
            }
            SelectSectionHeader(title: "Закреплённые", leadingPadding: 0)
        }
        .padding(Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
