//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The notice at the start of a direct chat or group timeline (Figma `Encryption notice`, 2012:51).
struct SelectEncryptionNotice: View {
    let text: String
    
    var body: some View {
        HStack(spacing: Spacing.s8) {
            SelectIconView(.lock, size: 16, relativeTo: .footnote)
                .foregroundStyle(.select.textSecondary)
            
            Text(text)
                .font(.select.caption)
                .foregroundStyle(.select.textSecondary)
                .multilineTextAlignment(.leading)
        }
        // Figma: 12 × 6 pt; the vertical 6 is off-grid, the nearest token (design-system.md).
        .padding(.horizontal, Spacing.s12)
        .padding(.vertical, Spacing.s4)
        .background(.select.bgCard, in: RoundedRectangle(cornerRadius: Radius.button, style: .continuous))
        .opacity(0.9)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Previews

struct SelectEncryptionNotice_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            SelectEncryptionNotice(text: "Переписка защищена шифрованием и не удаляется")
            SelectEncryptionNotice(text: "Открытая группа, сообщения зашифрованы")
        }
        .padding(Spacing.s16)
        .background(Color.select.bgTimeline)
        .previewLayout(.sizeThatFits)
    }
}
