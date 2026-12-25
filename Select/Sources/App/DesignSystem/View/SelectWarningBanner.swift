//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A warning with an optional action (Figma `Warning banner`, 2012:44): the bar under a chat header or a card on a screen.
struct SelectWarningBanner: View {
    enum Style {
        /// Under the chat header, from edge to edge: a new device of the other person (1:689).
        case bar
        /// A text in the flow of a screen (1:110).
        case card(icon: SelectIcon = .warning)
        /// A card with a title and its icon in a circle (1:2802).
        case callout(title: String, icon: SelectIcon)
    }
    
    struct Action {
        let title: String
        let perform: () -> Void
    }
    
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let text: String
    var style = Style.bar
    var action: Action?
    
    var body: some View {
        switch style {
        case .bar:
            content
                .padding(.horizontal, Spacing.s16)
                .padding(.vertical, Spacing.s10)
                .background(Color.select.bgWarning)
        case .card:
            content
                .padding(.horizontal, Spacing.s16)
                .padding(.vertical, Spacing.s12)
                .background(.select.bgWarning, in: cardShape)
        case .callout:
            content
                .padding(Spacing.s16)
                .background(.select.bgWarning, in: cardShape)
                .overlay {
                    cardShape.strokeBorder(.select.badgeAdmin, lineWidth: 1)
                }
        }
    }
    
    private var cardShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
    }
    
    private var content: some View {
        // At accessibility sizes the button goes under the text.
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s12)) : AnyLayout(HStackLayout(spacing: Spacing.s8))
        return layout {
            message
            
            if let action {
                Button(action: action.perform) {
                    Text(action.title)
                        .font(.select.bodySecondaryEmphasis)
                        .foregroundStyle(.select.accent)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }
    
    @ViewBuilder
    private var message: some View {
        switch style {
        case .bar:
            HStack(spacing: Spacing.s8) {
                SelectIconView(.warningCircleFill, size: 20, relativeTo: .subheadline)
                    .foregroundStyle(.select.textPrimary)
                label(text, font: .select.bodySecondary, color: .select.textPrimary)
            }
        case .card(let icon):
            HStack(spacing: Spacing.s10) {
                SelectIconView(icon, size: 20, relativeTo: .subheadline)
                    .foregroundStyle(.select.textPrimary)
                label(text, font: .select.bodySecondary, color: .select.textPrimary)
            }
        case .callout(let title, let icon):
            HStack(alignment: .top, spacing: Spacing.s12) {
                SelectWarningIcon(icon: icon)
                VStack(alignment: .leading, spacing: Spacing.s4) {
                    label(title, font: .select.bodyEmphasis, color: .select.textPrimary)
                        .frame(minHeight: 26)
                    label(text, font: .select.bodySecondary, color: .select.textSecondary)
                        .lineSpacing(Spacing.s2)
                }
            }
        }
    }
    
    private func label(_ text: String, font: Font, color: Color) -> some View {
        Text(text)
            .font(font)
            .foregroundStyle(color)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The icon of a callout; the circle grows with it.
private struct SelectWarningIcon: View {
    @ScaledMetric(relativeTo: .body) private var side: CGFloat = 40
    let icon: SelectIcon
    
    var body: some View {
        SelectIconView(icon, size: 20)
            .foregroundStyle(.select.textOnBadge)
            .frame(width: side, height: side)
            .background(.select.badgeAdmin, in: Circle())
    }
}

// MARK: - Previews

struct SelectWarningBanner_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            SelectWarningBanner(text: "У собеседника новое устройство", action: .init(title: "Проверить") { })
            Group {
                SelectWarningBanner(text: "Никто из Select не попросит ключ. Не отправляйте его в переписку.", style: .card())
                SelectWarningBanner(text: "Включите доступ в Настройках iPhone: Select → Контакты",
                                    style: .callout(title: "Нет доступа к контактам", icon: .lockSimple))
            }
            .padding(.horizontal, Spacing.s16)
        }
        .padding(.vertical, Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
