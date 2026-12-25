//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The message the user answers (Figma «Поле ввода: ответ» 1:5996) or edits («Поле ввода: редактирование» 1:6074), at the top of the message field.
struct SelectComposerHeader: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let content: SelectComposerHeaderContent
    let onCancel: () -> Void
    
    var body: some View {
        HStack(spacing: Spacing.s8) {
            SelectIconView(content.kind == .reply ? .arrowBendUpLeft : .pencilSimple, size: 20)
                .foregroundStyle(.select.accent)
            
            VStack(alignment: .leading, spacing: 0) {
                Text(content.title)
                    .font(.select.captionEmphasis)
                    .foregroundStyle(.select.accent)
                if let text = content.text {
                    Text(text)
                        .font(.select.caption)
                        .foregroundStyle(.select.textSecondary)
                }
            }
            .lineLimit(dynamicTypeSize.isAccessibilitySize ? 2 : 1)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            
            Button(action: onCancel) {
                SelectIconView(.x, size: 20)
                    .foregroundStyle(.select.textSecondary)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(content.kind == .reply ? SL10n.a11ySelectCancelReply : SL10n.a11ySelectCancelEditing)
        }
        // The bar is as tall as the text.
        .fixedSize(horizontal: false, vertical: true)
        .padding(.leading, Spacing.s16)
        .padding(.vertical, Spacing.s2)
        .overlay(alignment: .bottom) {
            SelectDivider()
                .padding(.horizontal, Spacing.s16)
        }
    }
}
