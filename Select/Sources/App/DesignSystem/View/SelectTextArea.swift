//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A field for a few lines of text, e.g. a complaint's comment (Figma «Жалоба» 1:907, «Отклонить заявку» 1:4331).
struct SelectTextArea: View {
    let placeholder: String
    @Binding var text: String
    /// The caption inside the field, above the text.
    var title: String?
    var lineLimit = 2...5
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            if let title {
                Text(title)
                    .font(.select.caption)
                    .foregroundStyle(.select.textSecondary)
                    .accessibilityHidden(true)
            }
            TextField(title ?? placeholder, text: $text, prompt: Text(placeholder).foregroundStyle(.select.textSecondary), axis: .vertical)
                .font(.select.body)
                .foregroundStyle(.select.textPrimary)
                .tint(.select.accent)
                .lineLimit(lineLimit)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s12)
        .background(.select.bgInput, in: RoundedRectangle(cornerRadius: Radius.input, style: .continuous))
    }
}

// MARK: - Previews

struct SelectTextArea_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            SelectTextArea(placeholder: "Что произошло? Например, в переписке упомянут возраст 15 лет", text: .constant(""))
            SelectTextArea(placeholder: "Необязательно", text: .constant(""), title: "Комментарий")
            SelectTextArea(placeholder: "О чём группа", text: .constant("Ужины и встречи в центре города"), lineLimit: 1...5)
        }
        .padding(Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
