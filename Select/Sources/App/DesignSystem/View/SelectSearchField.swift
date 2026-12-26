//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The search field of chats, groups, members and cities (Figma `Search field`, 2011:54).
struct SelectSearchField: View {
    /// Works next to the caller's own `focused`: both follow the same field.
    @FocusState private var isFocused: Bool
    
    let prompt: String
    @Binding var text: String
    /// 44 pt in Figma «Новый чат: нет доступа к контактам» 1:2802, 48 pt in «Вход: выбор страны» 1:5312.
    var minHeight: CGFloat = 44
    /// 16 pt in the 48 pt field.
    var horizontalPadding: CGFloat = Spacing.s16
    /// `bgCard` on `bg/grouped`.
    var fill = Color.select.bgInput
    
    var body: some View {
        HStack(spacing: Spacing.s8) {
            SelectIconView(.magnifyingGlass, size: 20)
                .foregroundStyle(.select.textSecondary)
            
            TextField(prompt, text: $text, prompt: Text(prompt).foregroundStyle(.select.textSecondary))
                .font(.select.body)
                .foregroundStyle(.select.textPrimary)
                .tint(.select.accent)
                .focused($isFocused)
                .submitLabel(.search)
                .autocorrectionDisabled()
            
            if !text.isEmpty {
                clearButton
                    .transition(.selectPop)
            }
        }
        .selectAnimation(text.isEmpty)
        .padding(.horizontal, horizontalPadding)
        .frame(minHeight: minHeight)
        .background(fill, in: Capsule(style: .circular))
        .contentShape(Rectangle())
        // The field is shorter than its background.
        .onTapGesture { isFocused = true }
        .selectKeepsKeyboard()
    }
    
    /// Phosphor `x-circle` Fill, drawn from the Regular `x`.
    private var clearButton: some View {
        Button { text = "" } label: {
            SelectIconView(.x, size: 10)
                .foregroundStyle(.select.bgInput)
                .padding(Spacing.s3)
                .background(.select.textSecondary, in: Circle())
                .frame(minWidth: 24)
                .contentShape(Rectangle().inset(by: -Spacing.s10))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(SL10n.a11ySelectClearSearch)
    }
}

// MARK: - Previews

struct SelectSearchField_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            SelectSearchField(prompt: "Поиск", text: .constant(""))
            SelectSearchField(prompt: "Поиск", text: .constant("Москва"))
            SelectSearchField(prompt: "Поиск страны или кода", text: .constant(""), minHeight: 48, horizontalPadding: Spacing.s16)
        }
        .padding(Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
