//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The bubble's content for a file or an audio recording (Figma «Личный чат: файл и голосовое» 1:6625): a tap opens it.
struct SelectFileContent: View {
    @EnvironmentObject private var context: TimelineViewModel.Context
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let file: SelectFile
    let isOutgoing: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s8) {
            SelectScannedMedia(source: file.source, thumbnailSource: file.thumbnailSource) {
                row
                    .contentShape(Rectangle())
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isButton)
                    .onTapGesture {
                        context.send(viewAction: .mediaTapped(itemID: file.itemID))
                    }
            }
            
            if let caption = file.caption {
                SelectMessageBody(text: caption)
            }
        }
    }
    
    private var row: some View {
        // At accessibility sizes the icon would leave a column of a few letters.
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout = isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s8)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
        return layout {
            SelectIconView(file.isPDF ? .filePDFFill : .fileText, size: 20)
                .foregroundStyle(isOutgoing ? .select.textOnAccent : .select.accent)
                .frame(minWidth: 44, minHeight: 44)
                .background(isOutgoing ? Color.select.accent : Color.select.accentSubtle,
                            in: RoundedRectangle(cornerRadius: Radius.inputCompact, style: .continuous))
            VStack(alignment: .leading, spacing: 0) {
                Text(file.filename)
                    .font(.select.bodySecondaryMedium)
                    .foregroundStyle(.select.textPrimary)
                    .lineLimit(isStacked ? nil : 2)
                    .truncationMode(.middle)
                Text(file.detail)
                    .font(.select.caption)
                    .foregroundStyle(isOutgoing ? .select.bubbleOwnSecondary : .select.textSecondary)
            }
        }
    }
}
