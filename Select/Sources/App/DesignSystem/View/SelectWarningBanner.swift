//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The banner under a chat header: a new device of the other person and other warnings (Figma `Warning banner`, 2012:44).
struct SelectWarningBanner: View {
    let text: String
    var actionTitle: String?
    var action: (() -> Void)?
    
    var body: some View {
        HStack(spacing: Spacing.s12) {
            SelectIconView(.warningCircle, size: 20)
                .foregroundStyle(.select.textPrimary)
            
            Text(text)
                .font(.select.bodySecondary)
                .foregroundStyle(.select.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            if let actionTitle, let action {
                Button(actionTitle, action: action)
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
            SelectWarningBanner(text: "У собеседника новое устройство", actionTitle: "Проверить") { }
            SelectWarningBanner(text: "Пользователь ограничил сообщения")
        }
        .padding(.vertical, Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
