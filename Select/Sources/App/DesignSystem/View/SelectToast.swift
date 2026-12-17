//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A short confirmation at the top of the screen for 2–3 seconds (Figma `Toast`, 2016:89).
struct SelectToast: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let text: String
    var icon: SelectIcon? = .check
    
    var body: some View {
        HStack(spacing: Spacing.s8) {
            if let icon {
                SelectIconView(icon, size: 18, relativeTo: .subheadline)
                    .foregroundStyle(.select.accent)
            }
            Text(text)
                .font(.select.bodySecondary)
                .foregroundStyle(.select.textPrimary)
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s12)
        // The shadow is the shape's: on the whole view the text would cast one too.
        .background {
            shape
                .fill(.select.bgCard)
                .selectShadow(SelectShadow.toast)
        }
        .accessibilityElement(children: .combine)
    }
    
    /// The ends of a capsule as tall as several lines would cut into the text.
    private var shape: AnyShape {
        dynamicTypeSize.isAccessibilitySize ? AnyShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous)) : AnyShape(Capsule(style: .circular))
    }
}

// MARK: - Previews

struct SelectToast_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            SelectToast(text: "Сообщение отправлено")
            SelectToast(text: "Скопировано", icon: nil)
        }
        .padding(Spacing.s24)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
