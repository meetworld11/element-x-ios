//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The search field of chats, groups, members and cities (Figma `Search field`, 2011:54).
struct SelectSearchField: View {
    let prompt: String
    @Binding var text: String
    
    var body: some View {
        HStack(spacing: Spacing.s8) {
            SelectIconView(.magnifyingGlass, size: 20)
                .foregroundStyle(.select.textSecondary)
            
            TextField(prompt, text: $text, prompt: Text(prompt).foregroundStyle(.select.textSecondary))
                .font(.select.body)
                .foregroundStyle(.select.textPrimary)
                .tint(.select.accent)
                .submitLabel(.search)
                .autocorrectionDisabled()
        }
        .padding(.horizontal, Spacing.s12)
        .frame(minHeight: 40)
        .background(.select.bgInput, in: Capsule(style: .circular))
    }
}

// MARK: - Previews

struct SelectSearchField_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            SelectSearchField(prompt: "Поиск", text: .constant(""))
            SelectSearchField(prompt: "Поиск", text: .constant("Москва"))
        }
        .padding(Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
