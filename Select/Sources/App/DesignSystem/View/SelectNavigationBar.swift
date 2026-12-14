//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The screen header (Figma `Navigation bar`, 2016:31).
///
/// Large title for the root screens of tabs, back for nested screens, chat for the chat header
/// with the avatar, subtitle and video call button.
struct SelectNavigationBar: View {
    enum Style {
        case largeTitle(String, action: Action?)
        case back(String, onBack: () -> Void)
        case chat(Chat)
    }
    
    struct Action {
        let icon: SelectIcon
        let label: String
        let perform: () -> Void
    }
    
    struct Chat {
        let title: String
        let subtitle: String
        var avatar: Image?
        let onBack: () -> Void
        var onCall: (() -> Void)?
    }
    
    let style: Style
    
    var body: some View {
        switch style {
        case .largeTitle(let title, let action):
            HStack(alignment: .lastTextBaseline, spacing: Spacing.s12) {
                Text(title)
                    .font(.select.titleLarge)
                    .foregroundStyle(.select.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                if let action {
                    iconButton(action.icon, size: 28, label: action.label, action: action.perform)
                }
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.top, Spacing.s32)
            .padding(.bottom, Spacing.s8)
            .frame(maxWidth: .infinity, alignment: .bottom)
            .background(Color.select.bgScreen)
        case .back(let title, let onBack):
            compactBar(onBack: onBack) {
                Text(title)
                    .font(.select.bodyEmphasis)
                    .foregroundStyle(.select.textPrimary)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
            }
        case .chat(let chat):
            compactBar(onBack: chat.onBack) {
                SelectAvatar(name: chat.title, image: chat.avatar, size: .list)
                VStack(alignment: .leading, spacing: 0) {
                    Text(chat.title)
                        .font(.select.bodyEmphasis)
                        .foregroundStyle(.select.textPrimary)
                    Text(chat.subtitle)
                        .font(.select.caption)
                        .foregroundStyle(.select.textSecondary)
                }
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
                
                if let onCall = chat.onCall {
                    iconButton(.videoCamera, size: 26, label: SL10n.a11yVideoCall, action: onCall)
                }
            }
        }
    }
    
    private func compactBar(onBack: @escaping () -> Void, @ViewBuilder content: () -> some View) -> some View {
        HStack(spacing: Spacing.s12) {
            iconButton(.caretLeft, size: 24, label: SL10n.a11yBack, action: onBack)
            content()
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s8)
        .frame(minHeight: 64)
        .background(Color.select.bgScreen)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(.select.borderDivider)
                .frame(height: 1)
        }
    }
    
    private func iconButton(_ icon: SelectIcon, size: CGFloat, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            SelectIconView(icon, size: size)
                .foregroundStyle(.select.accent)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

// MARK: - Previews

struct SelectNavigationBar_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            SelectNavigationBar(style: .largeTitle("Чаты", action: .init(icon: .plusCircle, label: "Новый чат") { }))
            SelectNavigationBar(style: .back("Настройки") { })
            SelectNavigationBar(style: .chat(.init(title: "Ужины в центре", subtitle: "Москва · 1 548 участников", onBack: { }, onCall: { })))
        }
        .background(Color.select.bgTimeline)
        .previewLayout(.sizeThatFits)
    }
}
