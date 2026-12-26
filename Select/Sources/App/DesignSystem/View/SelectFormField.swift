//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A row of a form in a card: the title on the left, the value typed on the right, an error under the title.
struct SelectFormField: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @FocusState private var isFocused: Bool
    
    let title: String
    let placeholder: String
    @Binding var text: String
    var errorMessage: String?
    var isLongText = false
    var accessibilityIdentifier = ""
    
    var body: some View {
        // Long texts and large letters need the whole width.
        let isStacked = isLongText || dynamicTypeSize.isAccessibilitySize
        let layout = isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s2)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
        VStack(alignment: .leading, spacing: 0) {
            layout {
                Text(title)
                    .font(.select.body)
                    .foregroundStyle(.select.textPrimary)
                    .accessibilityHidden(true)
                    .layoutPriority(isStacked ? 0 : 1)
                
                TextField(title,
                          text: $text,
                          prompt: Text(placeholder).foregroundStyle(.select.textSecondary),
                          axis: isLongText ? .vertical : .horizontal)
                    .lineLimit(isLongText ? 1...5 : 1...1)
                    .font(.select.body)
                    .foregroundStyle(errorMessage == nil ? .select.textPrimary : .select.danger)
                    .tint(.select.accent)
                    .multilineTextAlignment(isStacked ? .leading : .trailing)
                    .focused($isFocused)
                    // The empty prompt of a field would leave it without a name.
                    .accessibilityLabel(title)
                    .accessibilityHint(errorMessage ?? "")
                    .accessibilityIdentifier(accessibilityIdentifier)
            }
            if let errorMessage {
                Text(errorMessage)
                    .font(.select.caption)
                    .foregroundStyle(.select.danger)
                    .accessibilityHidden(true) // The hint of the field.
            }
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s8)
        .frame(minHeight: 52)
        .selectAnimation(errorMessage)
        .contentShape(Rectangle())
        // The field is smaller than the row.
        .onTapGesture { isFocused = true }
        .selectKeepsKeyboard()
    }
}

// MARK: - Previews

struct SelectFormField_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: 0) {
            SelectFormField(title: "Название", placeholder: "Например, Ужины в центре", text: .constant(""))
            SelectDivider()
            SelectFormField(title: "Ник", placeholder: "nick", text: .constant("anna"), errorMessage: "Этот ник уже занят")
            SelectDivider()
            SelectFormField(title: "Описание", placeholder: "О чём группа", text: .constant("Ужины и встречи в центре города"), isLongText: true)
        }
        .selectCard()
        .padding(Spacing.s16)
        .frame(width: 402)
        .background(Color.select.bgGrouped)
        .previewLayout(.sizeThatFits)
    }
}
