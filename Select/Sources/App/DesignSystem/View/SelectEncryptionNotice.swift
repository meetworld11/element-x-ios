//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The notice at the start of a direct chat or group timeline (Figma `Encryption notice`, 2012:51; 1:689, dark 1:770).
struct SelectEncryptionNotice: View {
    let text: String
    
    var body: some View {
        HStack(spacing: Spacing.s6) {
            SelectIconView(.lockSimple, size: 16, relativeTo: .footnote)
                .foregroundStyle(.select.textSecondary)
            
            Text(text)
                .font(.select.caption)
                .foregroundStyle(.select.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, Spacing.s12)
        .padding(.vertical, Spacing.s6)
        .background(Color.select.bgCard.opacity(0.8), in: RoundedRectangle(cornerRadius: Radius.inputCompact, style: .continuous))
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
