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
                .opacity(0.02)
                .accessibilityLabel(accessibilityLabel)
                .accessibilityIdentifier(accessibilityIdentifier)
            
            HStack(spacing: Spacing.s8) {
                ForEach(0..<length, id: \.self) { index in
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
            .select.borderDivider
        }
        return Text(index < characters.count ? String(characters[index]) : "")
            .font(.select.titleSection)
            .foregroundStyle(.select.textPrimary)
            .frame(width: 44, height: 44)
            .background(.select.bgInput, in: RoundedRectangle(cornerRadius: Radius.input, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.input, style: .continuous)
                    .strokeBorder(border, lineWidth: 1.5)
            }
            .frame(maxWidth: .infinity)
    }
}
