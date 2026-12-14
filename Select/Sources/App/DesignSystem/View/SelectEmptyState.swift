//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The empty state of a list: an icon, a title and an explanation (Figma `Empty state`, 2016:109).
struct SelectEmptyState: View {
    let icon: SelectIcon
    let title: String
    let message: String
    
    var body: some View {
        VStack(spacing: Spacing.s12) {
            SelectIconView(icon, size: 32)
                .foregroundStyle(.select.accent)
                .frame(width: 72, height: 72)
                .background(.select.bgSecondary, in: Circle())
            
            Text(title)
                .font(.select.bodyEmphasis)
                .foregroundStyle(.select.textPrimary)
            
            Text(message)
                .font(.select.bodySecondary)
                .foregroundStyle(.select.textSecondary)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: 320)
        .padding(.vertical, Spacing.s32)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Previews

struct SelectEmptyState_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        SelectEmptyState(icon: .house,
                         title: "В этом городе пока нет групп",
                         message: "Выберите другой город или подождите, пока админы откроют группы.")
            .frame(maxWidth: .infinity)
            .background(Color.select.bgScreen)
            .previewLayout(.sizeThatFits)
    }
}
