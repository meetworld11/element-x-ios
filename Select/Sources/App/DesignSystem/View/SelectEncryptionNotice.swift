//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The notice at the start of a direct chat or group timeline (Figma `Encryption notice`, 2012:51; 1:689, dark 1:770).
struct SelectEncryptionNotice: View {
    var icon = SelectIcon.lockSimple
    let text: String
    
    var body: some View {
        HStack(spacing: Spacing.s6) {
            SelectIconView(icon, size: 16, relativeTo: .footnote)
                .foregroundStyle(.select.textSecondary)
            
            Text(text)
                .font(.select.caption)
                .foregroundStyle(.select.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Previews

struct SelectEncryptionNotice_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            SelectEncryptionNotice(text: "Переписка защищена шифрованием и не удаляется")
            SelectEncryptionNotice(icon: .globe, text: "Новые участники видят сообщения с момента вступления")
        }
        .padding(Spacing.s16)
        .background(Color.select.bgTimeline)
        .previewLayout(.sizeThatFits)
    }
}
