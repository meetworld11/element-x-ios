//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The button under a Manager's or Admin's group message that opens a direct chat with the author
/// (Figma `Write privately`, 2014:40).
struct SelectWritePrivatelyButton: View {
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.s8) {
                SelectIconView(.chatCircleText, size: 20)
                Text(SL10n.actionWritePrivately)
                    .font(.select.button)
                    .multilineTextAlignment(.leading)
            }
            .foregroundStyle(.select.accent)
            .padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s4)
            .frame(minHeight: 40)
            .background(.select.bgCard, in: Capsule(style: .circular))
            .overlay {
                Capsule(style: .circular)
                    .strokeBorder(.select.borderDivider, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Previews

struct SelectWritePrivatelyButton_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        SelectWritePrivatelyButton { }
            .padding(Spacing.s16)
            .background(Color.select.bgTimeline)
            .previewLayout(.sizeThatFits)
    }
}
