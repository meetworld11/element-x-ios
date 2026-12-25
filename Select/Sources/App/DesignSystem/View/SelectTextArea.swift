//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A field for a few lines of text, e.g. a complaint's comment (Figma «Жалоба» 1:907, «Отклонить запрос» 1:4331).
struct SelectTextArea: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @FocusState private var isFocused: Bool
    
    let placeholder: String
    @Binding var text: String
    /// The caption inside the field, above the text.
    var title: String?
    var lineLimit = 2...5
    /// The smaller field with 15 pt text (Figma «Управление группой: отклонить с причиной» 1:4220).
    var isCompact = false
    /// `bgCard` on `bg/grouped`.
    var fill = Color.select.bgInput
    
    /// A placeholder doesn't make the field taller, so at accessibility sizes it gets more lines from the start.
    private var visibleLines: ClosedRange<Int> {
        guard dynamicTypeSize.isAccessibilitySize, lineLimit.lowerBound > 1 else { return lineLimit }
        return max(lineLimit.lowerBound, 5)...max(lineLimit.upperBound, 7)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            if let title {
                Text(title)
                    .font(.select.caption)
                    .foregroundStyle(.select.textSecondary)
                    .accessibilityHidden(true)
            }
            TextField(title ?? placeholder, text: $text, prompt: Text(placeholder).foregroundStyle(.select.textSecondary), axis: .vertical)
                .font(isCompact ? .select.bodySecondary : .select.body)
                .foregroundStyle(.select.textPrimary)
                .tint(.select.accent)
                .lineLimit(visibleLines)
                .focused($isFocused)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, isCompact ? Spacing.s12 : Spacing.s16)
        .padding(.vertical, isCompact ? Spacing.s8 : Spacing.s12)
        .background(fill, in: RoundedRectangle(cornerRadius: isCompact ? Radius.inputCompact : Radius.input, style: .continuous))
        // The field is smaller than its background.
        .onTapGesture { isFocused = true }
        .selectKeepsKeyboard()
    }
}

// MARK: - Previews

struct SelectTextArea_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            SelectTextArea(placeholder: "Что произошло? Например, в переписке упомянут возраст 15 лет", text: .constant(""))
            SelectTextArea(placeholder: "Необязательно", text: .constant(""), title: "Комментарий", isCompact: true)
            SelectTextArea(placeholder: "О чём группа", text: .constant("Ужины и встречи в центре города"), lineLimit: 1...5)
        }
        .padding(Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
