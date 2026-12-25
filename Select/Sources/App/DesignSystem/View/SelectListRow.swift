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
        /// Adding something, undoing a block.
        case accent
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
    
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let title: String
    var icon: SelectIcon?
    /// The colour of the icon's tile.
    var tint = SelectTint.green
    /// The second line, e.g. the value of a long field or what an option means.
    var subtitle: String?
    /// An error of the row's value.
    var isSubtitleDanger = false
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
                .modifier(RowChrome(icon: icon, tint: tint, minHeight: minHeight))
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
        .modifier(RowChrome(icon: icon, tint: tint, minHeight: minHeight))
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
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(style == .accent ? .select.bodyEmphasis : .select.body)
                .foregroundStyle(titleColor)
            if let subtitle {
                Text(subtitle)
                    .font(.select.caption)
                    .foregroundStyle(isSubtitleDanger ? .select.danger : .select.textSecondary)
            }
        }
        .multilineTextAlignment(.leading)
    }
    
    private var titleColor: Color {
        switch style {
        case .default: .select.textPrimary
        case .danger: .select.danger
        case .accent: .select.accent
        }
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
        }
    }
    
    private var chevron: some View {
        SelectIconView(.caretRight, size: 16)
            .foregroundStyle(.select.textSecondary)
    }
    
    private var isSelected: Bool {
        switch accessory {
        case .radio(true): true
        default: false
        }
    }
}

/// The icon, paddings, height, background and divider shared by every row kind.
private struct RowChrome: ViewModifier {
    let icon: SelectIcon?
    let tint: SelectTint
    let minHeight: CGFloat
    /// Up to the text after the tile.
    @ScaledMetric(relativeTo: .largeTitle) private var tileSize: CGFloat = 30
    
    func body(content: Content) -> some View {
        HStack(spacing: Spacing.s12) {
            if let icon {
                SelectIconTile(icon, tint: tint)
            }
            content
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s8)
        .frame(minHeight: minHeight)
        .overlay(alignment: .bottom) {
            SelectDivider()
                .padding(.leading, icon == nil ? Spacing.s16 : Spacing.s16 + tileSize + Spacing.s12)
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
            SelectListRow(title: "Выйти", icon: .bell, tint: .grey, style: .danger) { }
            SelectListRow(title: "Разблокировать", style: .accent) { }
            SelectListRow(title: "Город", icon: .bell, tint: .orange, subtitle: "Не загрузился", isSubtitleDanger: true)
            SelectListRow(title: "Уведомления", icon: .bell, accessory: .chevron) { }
            SelectListRow(title: "Безопасность", icon: .bell, accessory: .detail("Ключ, устройства")) { }
            SelectListRow(title: "Уведомления", icon: .bell, accessory: .toggle(.constant(true)))
            SelectListRow(title: "Все", icon: .bell, accessory: .radio(isSelected: true)) { }
            SelectListRow(title: "Никто", accessory: .radio(isSelected: false), minHeight: 48) { }
            SelectListRow(title: "Жалобы", icon: .flag, accessory: .detail("3"), minHeight: 56) { }
        }
        .padding(.vertical, Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
