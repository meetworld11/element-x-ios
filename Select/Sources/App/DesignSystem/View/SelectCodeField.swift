//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A one-time code in separate boxes (Figma «Ввод кода» 1:36, «Сброс ключей: код из WhatsApp» 2041:84).
///
/// The real input is an invisible text field under the boxes, so the keyboard and code autofill fill it.
struct SelectCodeField: View {
    @Binding var code: String
    var length = 6
    var hasError = false
    var isFocused: FocusState<Bool>.Binding
    var accessibilityLabel: String
    var accessibilityIdentifier: String
    
    var body: some View {
        ZStack {
            TextField("", text: $code)
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
                .focused(isFocused)
                // The digits would show through beside the boxes.
                .foregroundStyle(.clear)
                .tint(.clear)
                .opacity(0.02)
                .accessibilityLabel(accessibilityLabel)
                .accessibilityIdentifier(accessibilityIdentifier)
            
            HStack(spacing: 0) {
                ForEach(0..<length, id: \.self) { index in
                    if index > 0 {
                        Spacer(minLength: Spacing.s4)
                    }
                    box(index)
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        .onTapGesture { isFocused.wrappedValue = true }
    }
    
    private func box(_ index: Int) -> some View {
        let characters = Array(code)
        let border: Color = if hasError {
            .select.danger
        } else if isFocused.wrappedValue, index == characters.count {
            .select.accent
        } else {
            .clear
        }
        return Text(index < characters.count ? String(characters[index]) : "")
            .font(.select.titleSection)
            .foregroundStyle(hasError ? .select.danger : .select.textPrimary)
            .frame(width: 50)
            .frame(minHeight: 58)
            .background(.select.bgInput, in: RoundedRectangle(cornerRadius: Radius.inputCompact, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.inputCompact, style: .continuous)
                    .strokeBorder(border, lineWidth: 2)
            }
    }
}

// MARK: - Previews

struct SelectCodeField_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            Field(code: "")
            Field(code: "481")
            Field(code: "481097", hasError: true)
        }
        .padding(Spacing.s24)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
    
    private struct Field: View {
        @FocusState private var isFocused: Bool
        let code: String
        var hasError = false
        
        var body: some View {
            SelectCodeField(code: .constant(code),
                            hasError: hasError,
                            isFocused: $isFocused,
                            accessibilityLabel: "Код из WhatsApp",
                            accessibilityIdentifier: "code")
        }
    }
}
