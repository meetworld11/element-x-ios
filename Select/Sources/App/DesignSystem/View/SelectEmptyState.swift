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
    var message: String?
    
    var body: some View {
        VStack(spacing: Spacing.s12) {
            SelectIconView(icon, size: 32)
                .foregroundStyle(.select.accent)
                .frame(width: 72, height: 72)
                .background(.select.bgSecondary, in: Circle())
            
            Text(title)
                .font(.select.bodyEmphasis)
                .foregroundStyle(.select.textPrimary)
            
            if let message {
                Text(message)
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textSecondary)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: 320)
        .padding(.vertical, Spacing.s32)
        .accessibilityElement(children: .combine)
    }
}

extension View {
    /// Centres an empty state in the free part of a scrolling screen, under its title and search.
    func selectCenteredInScreen() -> some View {
        modifier(CenteredInScreenModifier())
    }
}

private struct CenteredInScreenModifier: ViewModifier {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    func body(content: Content) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            // As tall as its text: a share of the screen would cut it.
            content
                .frame(maxWidth: .infinity)
        } else {
            content
                .frame(maxWidth: .infinity)
                .containerRelativeFrame(.vertical) { height, _ in height * 0.6 }
        }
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
