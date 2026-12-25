//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The screen header (Figma `Navigation bar`, 2016:31).
///
/// Title for the root screens of tabs (1:191, 1:915), back for nested screens (1:1311), chat for the chat header
/// with the avatar, subtitle and video call button (1:560, 1:689).
struct SelectNavigationBar: View {
    enum Style {
        /// With `menu` the button opens it instead of `action.perform`.
        case title(String, action: Action?, menu: [Action] = [])
        case back(String, onBack: () -> Void)
        case chat(Chat)
    }
    
    struct Action {
        let icon: SelectIcon
        let label: String
        var accessibilityIdentifier = ""
        let perform: () -> Void
    }
    
    struct Chat {
        let title: String
        var subtitle: String?
        var avatar: Image?
        /// A direct chat shows a lock after the name.
        var isEncrypted = false
        let onBack: () -> Void
        var onCall: (() -> Void)?
    }
    
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let style: Style
    
    var body: some View {
        switch style {
        case .title(let title, let action, let menu):
            HStack(spacing: 0) {
                let button = action.map { glassButton($0, menu: menu) }
                // As wide as the action, so the title stays in the middle of the screen.
                button?.hidden()
                Text(title)
                    .font(.select.bodyEmphasis)
                    .foregroundStyle(.select.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(titleLineLimit)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .accessibilityAddTraits(.isHeader)
                button
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.bottom, Spacing.s8)
        case .back(let title, let onBack):
            compactBar(spacing: 0, onBack: onBack) {
                Text(title)
                    .font(.select.bodyEmphasis)
                    .foregroundStyle(.select.textPrimary)
                    .lineLimit(titleLineLimit)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
            }
        case .chat(let chat):
            compactBar(spacing: Spacing.s8, onBack: chat.onBack) {
                SelectAvatar(name: chat.title, image: chat.avatar, size: .header)
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: Spacing.s6) {
                        Text(chat.title)
                            .font(.select.bodyEmphasis)
                            .foregroundStyle(.select.textPrimary)
                            .lineLimit(titleLineLimit)
                        if chat.isEncrypted {
                            SelectIconView(.lockSimpleFill, size: 16, accessibilityLabel: SL10n.a11ySelectEncrypted)
                                .foregroundStyle(.select.accent)
                        }
                    }
                    if let subtitle = chat.subtitle {
                        Text(subtitle)
                            .font(.select.caption)
                            .foregroundStyle(.select.textSecondary)
                            .lineLimit(titleLineLimit)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
                
                if let onCall = chat.onCall {
                    iconButton(.videoCamera, label: SL10n.a11yVideoCall, action: onCall)
                }
            }
        }
    }
    
    /// Names are cut to a line, but at the accessibility sizes too little of them would be left.
    private var titleLineLimit: Int {
        dynamicTypeSize.isAccessibilitySize ? 3 : 1
    }
    
    private func compactBar(spacing: CGFloat, onBack: @escaping () -> Void, @ViewBuilder content: () -> some View) -> some View {
        HStack(spacing: spacing) {
            iconButton(.caretLeft, label: SL10n.a11yBack, action: onBack)
            content()
        }
        .padding(.horizontal, Spacing.s8)
        .padding(.bottom, Spacing.s12)
        .background(Color.select.bgCard)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(.select.borderDivider)
                .frame(height: 1)
        }
    }
    
    private func glassButton(_ action: Action, menu: [Action]) -> some View {
        let label = SelectIconView(action.icon)
            .foregroundStyle(.select.accent)
            .frame(width: 44, height: 44)
            .contentShape(Circle())
            .selectGlass(in: Circle(), isInteractive: true)
            // As tall as the bar, whatever the text size.
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        return Group {
            if menu.isEmpty {
                Button(action: action.perform) { label }
            } else {
                Menu {
                    ForEach(menu, id: \.label) { item in
                        Button(action: item.perform) {
                            Label { Text(item.label) } icon: { Image(uiImage: item.icon.uiImage(size: 22) ?? UIImage()) }
                        }
                        .accessibilityIdentifier(item.accessibilityIdentifier)
                    }
                } label: { label }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(action.label)
        .accessibilityIdentifier(action.accessibilityIdentifier)
    }
    
    private func iconButton(_ icon: SelectIcon, size: CGFloat = 24, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            SelectIconView(icon, size: size)
                .foregroundStyle(.select.accent)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

// MARK: - Previews

struct SelectNavigationBar_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            SelectNavigationBar(style: .title("Чаты", action: .init(icon: .plusCircle, label: "Новый чат") { }))
            SelectNavigationBar(style: .title("Группы", action: nil))
            SelectNavigationBar(style: .back("Управление") { })
            SelectNavigationBar(style: .chat(.init(title: "Ужины в центре", subtitle: "Москва · 1 548 участников", onBack: { }, onCall: { })))
            SelectNavigationBar(style: .chat(.init(title: "Анна Смирнова", isEncrypted: true, onBack: { }, onCall: { })))
        }
        .background(Color.select.bgTimeline)
        .previewLayout(.sizeThatFits)
    }
}
