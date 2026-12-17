//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The screen header (Figma `Navigation bar`, 2016:31).
///
/// Large title for the root screens of tabs (1:191, 1:915), back for nested screens (1:1311), chat for the chat header
/// with the avatar, subtitle and video call button (1:560, 1:689).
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
        case .largeTitle(let title, let action):
            VStack(alignment: .leading, spacing: 0) {
                if let action {
                    // On its own line above the title.
                    iconButton(action.icon, size: 28, label: action.label, action: action.perform)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                Text(title)
                    .font(.select.titleLarge)
                    .foregroundStyle(.select.textPrimary)
                    .accessibilityAddTraits(.isHeader)
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.bottom, Spacing.s12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.select.bgScreen)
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
            SelectNavigationBar(style: .largeTitle("Чаты", action: .init(icon: .plusCircle, label: "Новый чат") { }))
            SelectNavigationBar(style: .largeTitle("Группы", action: nil))
            SelectNavigationBar(style: .back("Управление") { })
            SelectNavigationBar(style: .chat(.init(title: "Ужины в центре", subtitle: "Москва · 1 548 участников", onBack: { }, onCall: { })))
            SelectNavigationBar(style: .chat(.init(title: "Анна Смирнова", isEncrypted: true, onBack: { }, onCall: { })))
        }
        .background(Color.select.bgTimeline)
        .previewLayout(.sizeThatFits)
    }
}
