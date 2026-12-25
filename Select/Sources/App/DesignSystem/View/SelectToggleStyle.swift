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

extension ToggleStyle where Self == SelectCheckboxToggleStyle {
    /// The Select checkbox (Figma `Checkbox`, 2010:34): a round mark before the label.
    static var selectCheckbox: SelectCheckboxToggleStyle {
        SelectCheckboxToggleStyle()
    }
}

/// The Select checkbox (Figma `Checkbox`, 2010:34) for consents and the 18+ confirmation.
struct SelectCheckboxToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.s12) {
                SelectCheckmark(isChecked: configuration.isOn)
                    .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 5 }
                
                configuration.label
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textPrimary)
                    .multilineTextAlignment(.leading)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // One element even when the label has a link, so the toggle keeps its identifier.
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(configuration.isOn ? [.isSelected] : [])
    }
}

/// The round check mark of the Select checkbox: 24 pt.
struct SelectCheckmark: View {
    let isChecked: Bool
    
    var body: some View {
        ZStack {
            if isChecked {
                Circle()
                    .fill(.select.accent)
                CheckShape()
                    .stroke(.select.textOnAccent, style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
            } else {
                Circle()
                    .strokeBorder(.select.textSecondary, lineWidth: 2)
            }
        }
        .frame(width: 24, height: 24)
        .accessibilityHidden(true)
    }
    
    /// The tick from the Figma component, in its 24 pt box.
    private nonisolated struct CheckShape: Shape {
        func path(in rect: CGRect) -> Path {
            let scale = rect.width / 24
            var path = Path()
            path.move(to: CGPoint(x: 7 * scale, y: 12.5 * scale))
            path.addLine(to: CGPoint(x: 10.2 * scale, y: 15.7 * scale))
            path.addLine(to: CGPoint(x: 17 * scale, y: 9 * scale))
            return path
        }
    }
}

/// The Select radio mark (Figma `Radio`, 2010:29) for picking one option in a list: 24 pt.
struct SelectRadioMark: View {
    let isSelected: Bool
    
    var body: some View {
        ZStack {
            if isSelected {
                Circle()
                    .strokeBorder(.select.accent, lineWidth: 2)
                Circle()
                    .fill(.select.accent)
                    .frame(width: 12, height: 12)
            } else {
                Circle()
                    .strokeBorder(.select.textSecondary, lineWidth: 2)
            }
        }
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
                SelectCheckmark(isChecked: true)
                SelectCheckmark(isChecked: false)
            }
            
            Toggle("Мне есть 18 лет", isOn: .constant(true))
                .toggleStyle(.selectCheckbox)
            Toggle("Я принимаю правила Select и политику конфиденциальности", isOn: .constant(false))
                .toggleStyle(.selectCheckbox)
        }
        .padding(Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
