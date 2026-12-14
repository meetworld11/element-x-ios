//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The confirmation sheet (Figma `Bottom sheet`, 2016:101): the title, the explanation and the actions,
/// over the `overlay/scrim` dimming. A dangerous action uses the danger button, cancel the text button.
struct SelectBottomSheet<Actions: View>: View {
    let title: String
    let message: String
    @ViewBuilder let actions: Actions
    
    var body: some View {
        VStack(spacing: Spacing.s12) {
            Capsule(style: .circular)
                .fill(.select.borderDivider)
                .frame(width: 40, height: 5)
                .accessibilityHidden(true)
            
            Text(title)
                .font(.select.titleSection)
                .foregroundStyle(.select.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
            Text(message)
                .font(.select.bodySecondary)
                .foregroundStyle(.select.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            actions
        }
        .padding(.horizontal, Spacing.s20)
        .padding(.top, Spacing.s8)
        .padding(.bottom, Spacing.s32)
        .background(.select.bgCard,
                    in: UnevenRoundedRectangle(cornerRadii: .init(topLeading: Radius.sheet, topTrailing: Radius.sheet), style: .continuous))
    }
}

// MARK: - Previews

struct SelectBottomSheet_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: 0) {
            Spacer()
            SelectBottomSheet(title: "Заблокировать пользователя?",
                              message: "Он не сможет писать вам лично. Группы останутся общими.") {
                Button { } label: {
                    Text("Заблокировать").frame(maxWidth: .infinity)
                }
                .buttonStyle(.select(.danger))
                
                Button { } label: {
                    Text("Отмена").frame(maxWidth: .infinity)
                }
                .buttonStyle(.select(.text))
            }
        }
        .frame(height: 420)
        .background(Color.select.overlayScrim)
        .previewLayout(.sizeThatFits)
    }
}
