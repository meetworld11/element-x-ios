//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The message the user answers (Figma «Поле ввода: ответ» 1:5996) or edits («Поле ввода: редактирование» 1:6074), above the composer.
struct SelectComposerHeader: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let content: SelectComposerHeaderContent
    let onCancel: () -> Void
    
    var body: some View {
        HStack(spacing: content.kind == .reply ? Spacing.s12 : Spacing.s10) {
            switch content.kind {
            case .reply:
                Capsule(style: .circular)
                    .fill(.select.badgeAdmin)
                    .frame(width: 4)
                    .frame(minHeight: 45)
            case .edit:
                SelectIconView(.pencilSimpleFill, size: 20)
                    .foregroundStyle(.select.accent)
            }
            
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: Spacing.s6) {
                    if content.kind == .reply {
                        SelectIconView(.arrowBendUpLeft, size: 16, relativeTo: .subheadline)
                    }
                    Text(content.title)
                        .font(content.kind == .reply ? .select.bodySecondaryEmphasis : .select.captionEmphasis)
                }
                .foregroundStyle(.select.accent)
                if let text = content.text {
                    Text(text)
                        .font(.select.bodySecondary)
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
        .padding(.horizontal, Spacing.s12)
        .padding(.vertical, content.kind == .reply ? Spacing.s8 : Spacing.s10)
        .overlay(alignment: .bottom) {
            if content.kind == .edit {
                SelectDivider()
            }
        }
    }
}
