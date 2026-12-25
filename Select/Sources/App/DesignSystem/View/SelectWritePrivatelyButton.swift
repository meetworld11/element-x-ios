//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The button under someone's group message that opens a direct chat with the author
/// (Figma `Write privately`, 2014:40; 1:560, dark 1:626).
struct SelectWritePrivatelyButton: View {
    /// The chat is being found or created.
    var isLoading = false
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.s8) {
                SelectIconView(.chatCircleText, size: 18, relativeTo: .subheadline)
                    .opacity(isLoading ? 0 : 1)
                    .overlay {
                        if isLoading {
                            ProgressView()
                                .controlSize(.small)
                                .tint(.select.accent)
                        }
                    }
                Text(SL10n.actionWritePrivately)
                    .font(.select.bodySecondaryEmphasis)
                    .multilineTextAlignment(.leading)
            }
            .foregroundStyle(.select.accent)
            .padding(.horizontal, Spacing.s12)
            .frame(minHeight: 32)
            // Taller to the touch than it looks.
            .contentShape(Rectangle().inset(by: -Spacing.s6))
        }
        .buttonStyle(.plain)
        .disabled(isLoading)
        .fixedSize(horizontal: false, vertical: true)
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
