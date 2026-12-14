//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The Select text field (Figma `Text field`, 2011:53): 48 pt high, an accent border while focused,
/// a danger border and message on error.
struct SelectTextField: View {
    @FocusState private var isFocused: Bool
    
    let placeholder: String
    @Binding var text: String
    var errorMessage: String?
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            TextField(placeholder, text: $text, prompt: Text(placeholder).foregroundStyle(.select.textSecondary))
                .focused($isFocused)
                .accessibilityHint(errorMessage ?? "")
                .selectInputField(isFocused: isFocused, hasError: errorMessage != nil)
            
            if let errorMessage {
                Text(errorMessage)
                    .font(.select.caption)
                    .foregroundStyle(.select.danger)
            }
        }
    }
}

extension View {
    /// The chrome of a Select text field around any input view.
    func selectInputField(isFocused: Bool, hasError: Bool) -> some View {
        modifier(SelectInputFieldModifier(isFocused: isFocused, hasError: hasError))
    }
}

private struct SelectInputFieldModifier: ViewModifier {
    let isFocused: Bool
    let hasError: Bool
    
    func body(content: Content) -> some View {
        content
            .font(.select.body)
            .foregroundStyle(.select.textPrimary)
            .tint(.select.accent)
            .padding(.horizontal, Spacing.s16)
            .frame(minHeight: 48)
            .background(.select.bgInput, in: RoundedRectangle(cornerRadius: Radius.input, style: .continuous))
            .overlay {
                if let border {
                    RoundedRectangle(cornerRadius: Radius.input, style: .continuous)
                        .strokeBorder(border, lineWidth: 1.5)
                }
            }
    }
    
    private var border: Color? {
        if hasError {
            .select.danger
        } else if isFocused {
            .select.accent
        } else {
            nil
        }
    }
}

// MARK: - Previews

struct SelectTextField_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            SelectTextField(placeholder: "Имя группы", text: .constant(""))
            
            TextField("", text: .constant("Имя группы"))
                .selectInputField(isFocused: true, hasError: false)
            
            SelectTextField(placeholder: "Номер телефона", text: .constant("Имя группы"), errorMessage: "Введите номер полностью")
        }
        .padding(Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
