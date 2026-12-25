//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// What can be attached: a menu over the «+» of the composer.
struct SelectAttachmentPanel: View {
    let attachments: [SelectComposerToolbar.Attachment]
    let onSelect: (ComposerAttachmentType) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(attachments, id: \.title) { attachment in
                Button {
                    onSelect(attachment.type)
                } label: {
                    HStack(spacing: Spacing.s12) {
                        SelectIconView(attachment.icon, size: 22)
                        Text(attachment.title)
                            .font(.select.body)
                    }
                    .foregroundStyle(.select.textPrimary)
                    .padding(.leading, Spacing.s16)
                    .padding(.trailing, Spacing.s32)
                    .frame(minWidth: 200, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(attachment.accessibilityLabel)
            }
        }
        .padding(.vertical, Spacing.s8)
        .selectGlass(in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .selectShadow(SelectShadow.menu)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(SL10n.screenSelectComposerAttachment)
    }
}

// MARK: - Previews

struct SelectAttachmentPanel_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        SelectAttachmentPanel(attachments: SelectComposerToolbar.attachments) { _ in }
            .padding(Spacing.s12)
            .background(Color.select.bgTimeline)
            .previewLayout(.sizeThatFits)
    }
}
