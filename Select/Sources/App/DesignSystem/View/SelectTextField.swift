//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The sizes of the single-line fields in the Figma frames.
enum SelectInputFieldSize: CaseIterable {
    /// 56 pt without an outline: the phone number (Figma «Вход» 1:2).
    case large
    /// 52 pt with an outline: the forms in sheets (Figma «Настройки платформы: добавить город» 1:4559).
    case regular
    /// 44 pt without an outline: the fields inside a card (Figma «Настройки группы» 1:2710).
    case compact
}

/// The Select text field (Figma `Text field`, 2011:53): an accent border while focused, a danger border and message on error.
struct SelectTextField: View {
    @FocusState private var isFocused: Bool
    
    let placeholder: String
    @Binding var text: String
    var errorMessage: String?
    var size = SelectInputFieldSize.regular
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s6) {
            TextField(placeholder, text: $text, prompt: Text(placeholder).foregroundStyle(.select.textSecondary))
                .focused($isFocused)
                .accessibilityHint(errorMessage ?? "")
                .selectInputField(size: size, isFocused: isFocused, hasError: errorMessage != nil)
                // The field is shorter than its background.
                .onTapGesture { isFocused = true }
            
            if let errorMessage {
                Text(errorMessage)
                    .font(.select.captionMedium)
                    .foregroundStyle(.select.danger)
            }
        }
    }
}

extension View {
    /// The chrome of a Select text field around any input view.
    func selectInputField(size: SelectInputFieldSize = .large, isFocused: Bool, hasError: Bool) -> some View {
        modifier(SelectInputFieldModifier(size: size, isFocused: isFocused, hasError: hasError))
    }
}

private struct SelectInputFieldModifier: ViewModifier {
    let size: SelectInputFieldSize
    let isFocused: Bool
    let hasError: Bool
    
    private var shape: RoundedRectangle {
        // Not `.continuous`: at such a height its outline gets notches in the middle of the sides.
        RoundedRectangle(cornerRadius: size == .large ? Radius.input : Radius.inputCompact, style: .circular)
    }
    
    func body(content: Content) -> some View {
        content
            .font(.select.body)
            .foregroundStyle(.select.textPrimary)
            .tint(.select.accent)
            .padding(.horizontal, size == .compact ? Spacing.s12 : Spacing.s16)
            .padding(.vertical, Spacing.s8)
            .frame(minHeight: minHeight)
            .background(.select.bgInput, in: shape)
            .overlay { shape.strokeBorder(border, lineWidth: isFocused && !hasError ? 1.5 : 1) }
            .selectKeepsKeyboard()
    }
    
    private var minHeight: CGFloat {
        switch size {
        case .large: 56
        case .regular: 52
        case .compact: 44
        }
    }
    
    private var border: Color {
        if hasError {
            .select.danger
        } else if isFocused {
            .select.accent
        } else if size == .regular {
            .select.borderDivider
        } else {
            .clear
        }
    }
}

// MARK: - Previews

struct SelectTextField_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            ForEach(SelectInputFieldSize.allCases, id: \.self) { size in
                SelectTextField(placeholder: "Имя группы", text: .constant(""), size: size)
            }
            
            TextField("", text: .constant("Имя группы"))
                .selectInputField(isFocused: true, hasError: false)
            
            SelectTextField(placeholder: "Номер телефона", text: .constant("Имя группы"), errorMessage: "Введите номер полностью")
        }
        .padding(Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
