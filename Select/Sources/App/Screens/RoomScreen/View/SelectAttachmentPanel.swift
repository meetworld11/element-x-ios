//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// What can be attached, over the composer (Figma «Поле ввода: вложения» 1:6165).
struct SelectAttachmentPanel: View {
    let attachments: [SelectComposerToolbar.Attachment]
    let onSelect: (ComposerAttachmentType) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s12) {
            Text(SL10n.screenSelectComposerAttachment)
                .font(.select.bodyEmphasis)
                .foregroundStyle(.select.textPrimary)
                .accessibilityAddTraits(.isHeader)
            
            SelectAttachmentTiles(attachments: attachments, onSelect: onSelect)
        }
        .padding(Spacing.s16)
        .selectCard()
        .selectShadow(SelectShadow.menu)
    }
}

/// Reads the text size itself: the panel can keep the one it was created with.
private struct SelectAttachmentTiles: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let attachments: [SelectComposerToolbar.Attachment]
    let onSelect: (ComposerAttachmentType) -> Void
    
    var body: some View {
        // Side by side the titles don't fit at accessibility sizes.
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: Spacing.s8)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
        layout {
            ForEach(attachments, id: \.title) { attachment in
                SelectAttachmentTile(attachment: attachment) {
                    onSelect(attachment.type)
                }
            }
        }
    }
}

private struct SelectAttachmentTile: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let attachment: SelectComposerToolbar.Attachment
    let action: () -> Void
    
    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(HStackLayout(spacing: Spacing.s12)) : AnyLayout(VStackLayout(spacing: Spacing.s8))
        Button(action: action) {
            layout {
                SelectIconView(attachment.icon, size: 24)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .foregroundStyle(.select.textOnAccent)
                    .frame(width: 56, height: 56)
                    .background(.select.accent, in: Circle())
                Text(attachment.title)
                    .font(.select.bodySecondaryMedium)
                    .foregroundStyle(.select.textPrimary)
                    .frame(maxWidth: dynamicTypeSize.isAccessibilitySize ? .infinity : nil, alignment: .leading)
            }
            .padding(dynamicTypeSize.isAccessibilitySize ? Spacing.s8 : Spacing.s16)
            .frame(maxWidth: .infinity)
            .background(Color.select.bgSecondary.opacity(0.6), in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(attachment.accessibilityLabel)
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
