//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A settings list row (Figma `List row`, 2012:41): 52 pt high with a divider below.
struct SelectListRow: View {
    enum Style {
        case `default`
        /// Sign out, block, reset.
        case danger
    }
    
    enum Accessory {
        case none
        /// Opens another screen.
        case chevron
        /// Shows the current value and opens another screen.
        case detail(String)
        case toggle(Binding<Bool>)
        case radio(isSelected: Bool)
    }
    
    let title: String
    var icon: SelectIcon?
    var style: Style = .default
    var accessory: Accessory = .none
    var action: (() -> Void)?
    
    var body: some View {
        switch accessory {
        case .toggle(let isOn):
            Toggle(isOn: isOn) { titleView }
                .toggleStyle(.selectSwitch)
                .modifier(RowChrome(icon: icon, iconColor: iconColor))
        default:
            if let action {
                Button(action: action) { content }
                    .buttonStyle(PressedRowButtonStyle())
                    .accessibilityAddTraits(isSelected ? [.isSelected] : [])
            } else {
                content
                    .accessibilityElement(children: .combine)
            }
        }
    }
    
    private var content: some View {
        HStack(spacing: Spacing.s12) {
            if case .detail = accessory {
                // The title matters more than the value.
                titleView
                    .layoutPriority(1)
                Spacer(minLength: 0)
                accessoryView
            } else {
                titleView
                    .frame(maxWidth: .infinity, alignment: .leading)
                accessoryView
                    .layoutPriority(1)
            }
        }
        .modifier(RowChrome(icon: icon, iconColor: iconColor))
    }
    
    private var titleView: some View {
        Text(title)
            .font(.select.body)
            .foregroundStyle(style == .danger ? .select.danger : .select.textPrimary)
    }
    
    @ViewBuilder
    private var accessoryView: some View {
        switch accessory {
        case .none, .toggle:
            EmptyView()
        case .chevron:
            chevron
        case .detail(let value):
            HStack(spacing: Spacing.s8) {
                Text(value)
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                chevron
            }
        case .radio(let isSelected):
            SelectRadioMark(isSelected: isSelected)
        }
    }
    
    private var chevron: some View {
        SelectIconView(.caretRight, size: 16)
            .foregroundStyle(.select.textSecondary)
    }
    
    private var iconColor: Color {
        style == .danger ? .select.danger : .select.accent
    }
    
    private var isSelected: Bool {
        if case .radio(true) = accessory {
            true
        } else {
            false
        }
    }
}

/// The icon, paddings, height, background and divider shared by every row kind.
private struct RowChrome: ViewModifier {
    let icon: SelectIcon?
    let iconColor: Color
    
    func body(content: Content) -> some View {
        HStack(spacing: Spacing.s12) {
            if let icon {
                SelectIconView(icon)
                    .foregroundStyle(iconColor)
            }
            content
        }
        .padding(.horizontal, Spacing.s16)
        .frame(minHeight: 52)
        .background(Color.select.bgCard)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(.select.borderDivider)
                .frame(height: 1)
        }
        .contentShape(Rectangle())
    }
}

private struct PressedRowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay { configuration.isPressed ? Color.select.bgSecondary.opacity(0.5) : nil }
    }
}

// MARK: - Previews

struct SelectListRow_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: 0) {
            SelectListRow(title: "Уведомления", icon: .bell)
            SelectListRow(title: "Выйти", icon: .bell, style: .danger) { }
            SelectListRow(title: "Уведомления", icon: .bell, accessory: .chevron) { }
            SelectListRow(title: "Безопасность", icon: .bell, accessory: .detail("Ключ, устройства")) { }
            SelectListRow(title: "Уведомления", icon: .bell, accessory: .toggle(.constant(true)))
            SelectListRow(title: "Все", icon: .bell, accessory: .radio(isSelected: true)) { }
            SelectListRow(title: "Никто", accessory: .radio(isSelected: false)) { }
        }
        .padding(.vertical, Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
