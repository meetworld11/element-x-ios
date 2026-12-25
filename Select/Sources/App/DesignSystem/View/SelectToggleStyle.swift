//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

extension ToggleStyle where Self == SelectSwitchToggleStyle {
    /// The Select switch (Figma `Toggle`, 2010:25): the iOS switch, 51 × 31 pt, tinted with the accent.
    ///
    /// The off track is the system one; Figma draws it in `border/divider` (design-system.md).
    static var selectSwitch: SelectSwitchToggleStyle {
        SelectSwitchToggleStyle()
    }
}

struct SelectSwitchToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Toggle(configuration)
            .toggleStyle(.switch)
            .tint(.select.accent)
    }
}

/// The tick of the picked option of a list, as in the system lists: 24 pt, empty for the others.
struct SelectRadioMark: View {
    let isSelected: Bool
    
    var body: some View {
        SelectIconView(.checkBold, size: 20)
            .foregroundStyle(.select.accent)
            .opacity(isSelected ? 1 : 0)
            .frame(width: 24, height: 24)
            .accessibilityHidden(true)
    }
}

// MARK: - Previews

struct SelectToggleStyle_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(alignment: .leading, spacing: Spacing.s16) {
            HStack(spacing: Spacing.s16) {
                Toggle("", isOn: .constant(true))
                Toggle("", isOn: .constant(false))
            }
            .toggleStyle(.selectSwitch)
            .labelsHidden()
            
            HStack(spacing: Spacing.s16) {
                SelectRadioMark(isSelected: true)
                SelectRadioMark(isSelected: false)
            }
        }
        .padding(Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
