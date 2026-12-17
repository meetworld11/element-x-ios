//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A line of a card that explains something: the icon on its backdrop and the text (Figma «Уведомления» 1:2461, «Контакты» 1:2495).
struct SelectIconNote: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let icon: SelectIcon
    let text: String
    var color: Color = .select.accent
    var fill: Color = .select.accentSubtle
    var font: Font = .select.bodyMedium
    var spacing: CGFloat = Spacing.s16
    
    var body: some View {
        // Next to the icon the words don't fit at the accessibility sizes.
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s12)) : AnyLayout(HStackLayout(spacing: spacing))
        layout {
            SelectIconBackdrop(icon, size: 40, color: color, fill: fill)
            Text(text)
                .font(font)
                .foregroundStyle(.select.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(Spacing.s16)
    }
}

// MARK: - Previews

struct SelectIconNote_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: 0) {
            SelectIconNote(icon: .chatCircleText, text: "Новые сообщения")
            SelectDivider()
            SelectIconNote(icon: .eyeSlash, text: "Пропадёт переписка, которая хранится только на сервере",
                           color: .select.textSecondary, fill: .select.bgSecondary, font: .select.body)
        }
        .selectCard()
        .padding(Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
