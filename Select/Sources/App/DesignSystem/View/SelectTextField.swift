//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

extension View {
    /// The chrome of the phone number's field (Figma `Text field`, 2011:53): an accent border while focused, a danger one on error.
    func selectInputField(isFocused: Bool, hasError: Bool) -> some View {
        modifier(SelectInputFieldModifier(isFocused: isFocused, hasError: hasError))
    }
}

private struct SelectInputFieldModifier: ViewModifier {
    let isFocused: Bool
    let hasError: Bool
    
    private var shape: RoundedRectangle {
        // Not `.continuous`: at such a height its outline gets notches in the middle of the sides.
        RoundedRectangle(cornerRadius: Radius.input, style: .circular)
    }
    
    func body(content: Content) -> some View {
        content
            .font(.select.body)
            .foregroundStyle(.select.textPrimary)
            .tint(.select.accent)
            .padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s8)
            .frame(minHeight: 56)
            .background(.select.bgInput, in: shape)
            .overlay { shape.strokeBorder(border, lineWidth: isFocused && !hasError ? 1.5 : 1) }
            .selectKeepsKeyboard()
    }
    
    private var border: Color {
        if hasError {
            .select.danger
        } else if isFocused {
            .select.accent
        } else {
            .clear
        }
    }
}

// MARK: - Previews

struct SelectTextField_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            TextField("Имя группы", text: .constant(""))
                .selectInputField(isFocused: false, hasError: false)
            TextField("", text: .constant("Имя группы"))
                .selectInputField(isFocused: true, hasError: false)
            TextField("", text: .constant("Имя группы"))
                .selectInputField(isFocused: false, hasError: true)
        }
        .padding(Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
