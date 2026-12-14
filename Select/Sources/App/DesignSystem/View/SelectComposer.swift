//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The message composer (Figma `Composer`, 2014:68): attach, the field, then record or send.
///
/// With a `disabledNotice` it only says why the user can't write here.
struct SelectComposer: View {
    let placeholder: String
    @Binding var text: String
    var disabledNotice: String?
    var onAttach: () -> Void = { }
    var onRecord: () -> Void = { }
    var onSend: () -> Void = { }
    
    var body: some View {
        HStack(spacing: Spacing.s12) {
            if let disabledNotice {
                notice(disabledNotice)
            } else {
                editor
            }
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s12)
        .background(Color.select.bgScreen)
    }
    
    @ViewBuilder
    private var editor: some View {
        Button(action: onAttach) {
            SelectIconView(.paperclip)
                .foregroundStyle(.select.textSecondary)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(SL10n.a11yAttach)
        
        TextField(placeholder, text: $text, prompt: Text(placeholder).foregroundStyle(.select.textSecondary), axis: .vertical)
            .lineLimit(1...5)
            .font(.select.body)
            .foregroundStyle(.select.textPrimary)
            .tint(.select.accent)
            .padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s8)
            .frame(minHeight: 40)
            .background(.select.bgInput, in: RoundedRectangle(cornerRadius: Radius.full, style: .continuous))
        
        if text.isEmpty {
            roundButton(icon: .microphone, label: SL10n.a11yRecordVoice, action: onRecord)
        } else {
            roundButton(icon: .arrowRight, label: SL10n.a11ySend, action: onSend)
        }
    }
    
    private func roundButton(icon: SelectIcon, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            SelectIconView(icon, size: 20)
                .foregroundStyle(.select.textOnAccent)
                .frame(width: 44, height: 44)
                .background(.select.accent, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
    
    private func notice(_ text: String) -> some View {
        HStack(spacing: Spacing.s12) {
            SelectIconView(.lock, size: 20)
                .foregroundStyle(.select.badgeAdmin)
            Text(text)
                .font(.select.bodySecondary)
                .foregroundStyle(.select.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s12)
        .background(.select.bgInput, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Previews

struct SelectComposer_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            SelectComposer(placeholder: "Сообщение", text: .constant(""))
            SelectComposer(placeholder: "Сообщение", text: .constant("Буду в 21:00"))
            SelectComposer(placeholder: "Сообщение", text: .constant(""), disabledNotice: "Пользователь ограничил сообщения")
        }
        .padding(.vertical, Spacing.s16)
        .background(Color.select.bgTimeline)
        .previewLayout(.sizeThatFits)
    }
}
