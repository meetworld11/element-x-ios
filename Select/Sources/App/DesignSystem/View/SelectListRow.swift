//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A settings list row (Figma `List row`, 2012:41) with a divider below.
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
        /// One of several options (Figma «Пользователи: фильтры» 1:3906).
        case checkbox(isChecked: Bool)
    }
    
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let title: String
    var icon: SelectIcon?
    var style: Style = .default
    var accessory: Accessory = .none
    /// 48 pt for the options of a sheet or a setting (Figma 1:880, 1:1655), 56 pt in «Управление» (1:1225).
    var minHeight: CGFloat = 52
    var action: (() -> Void)?
    
    var body: some View {
        switch accessory {
        case .toggle(let isOn):
            Toggle(isOn: isOn) { titleView }
                .toggleStyle(.selectSwitch)
                .modifier(RowChrome(icon: icon, iconColor: iconColor, minHeight: minHeight))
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
            if case .detail(let value) = accessory {
                detail(value)
                chevron
            } else {
                titleView
                    .frame(maxWidth: .infinity, alignment: .leading)
                accessoryView
                    .layoutPriority(1)
            }
        }
        .modifier(RowChrome(icon: icon, iconColor: iconColor, minHeight: minHeight))
    }
    
    /// The title and the value side by side, one under another at the accessibility text sizes.
    @ViewBuilder
    private func detail(_ value: String) -> some View {
        let valueView = Text(value)
            .font(.select.bodySecondary)
            .foregroundStyle(.select.textSecondary)
        
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: Spacing.s4) {
                titleView
                valueView
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            // The title matters more than the value.
            titleView
                .layoutPriority(1)
            Spacer(minLength: 0)
            valueView
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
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
        case .chevron, .detail:
            chevron
        case .radio(let isSelected):
            SelectRadioMark(isSelected: isSelected)
        case .checkbox(let isChecked):
            SelectCheckmark(isChecked: isChecked)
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
        switch accessory {
        case .radio(true), .checkbox(true): true
        default: false
        }
    }
}

/// The icon, paddings, height, background and divider shared by every row kind.
private struct RowChrome: ViewModifier {
    let icon: SelectIcon?
    let iconColor: Color
    let minHeight: CGFloat
    
    func body(content: Content) -> some View {
        HStack(spacing: Spacing.s12) {
            if let icon {
                SelectIconView(icon)
                    .foregroundStyle(iconColor)
            }
            content
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s8)
        .frame(minHeight: minHeight)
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
            SelectListRow(title: "Никто", accessory: .radio(isSelected: false), minHeight: 48) { }
            SelectListRow(title: "Модель", accessory: .checkbox(isChecked: true), minHeight: 48) { }
            SelectListRow(title: "Менеджер", accessory: .checkbox(isChecked: false), minHeight: 48) { }
            SelectListRow(title: "Жалобы", icon: .flag, accessory: .detail("3"), minHeight: 56) { }
        }
        .padding(.vertical, Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
