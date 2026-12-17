//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The banner under a chat header: a new device of the other person and other warnings (Figma `Warning banner`, 2012:44).
struct SelectWarningBanner: View {
    struct Action {
        let title: String
        let perform: () -> Void
    }
    
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let text: String
    var action: Action?
    
    /// At accessibility sizes the button goes under the text.
    private var layout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s12)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
    }
    
    var body: some View {
        layout {
            HStack(spacing: Spacing.s12) {
                SelectIconView(.warningCircle, size: 20)
                    .foregroundStyle(.select.textPrimary)
                
                Text(text)
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            
            if let action {
                Button(action.title, action: action.perform)
                    .font(.select.bodySecondaryEmphasis)
                    .foregroundStyle(.select.accent)
                    .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s12)
        .background(Color.select.bgWarning)
    }
}

// MARK: - Previews

struct SelectWarningBanner_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            SelectWarningBanner(text: "У собеседника новое устройство", action: .init(title: "Проверить") { })
            SelectWarningBanner(text: "Пользователь ограничил сообщения")
        }
        .padding(.vertical, Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
