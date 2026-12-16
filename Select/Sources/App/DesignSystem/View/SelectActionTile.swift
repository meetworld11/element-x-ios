//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// An action under a person's header (Figma «Профиль пользователя» 1:843): an icon over a short title.
struct SelectActionTile: View {
    enum Kind {
        case regular
        /// The main action, on the accent.
        case prominent
        /// Blocking.
        case danger
        /// Undoing a block.
        case accent
    }
    
    let title: String
    let icon: SelectIcon
    var kind = Kind.regular
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: Spacing.s4) {
                SelectIconView(icon)
                Text(title)
                    .font(.select.captionEmphasis)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.horizontal, Spacing.s4)
            .frame(maxWidth: .infinity, minHeight: 64)
        }
        .buttonStyle(SelectActionTileStyle(kind: kind))
    }
}

private struct SelectActionTileStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    let kind: SelectActionTile.Kind
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(foreground)
            .background(kind == .prominent ? Color.select.accent : Color.select.bgSecondary,
                        in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.4)
    }
    
    private var foreground: Color {
        switch kind {
        case .regular: .select.textPrimary
        case .prominent: .select.textOnAccent
        case .danger: .select.danger
        case .accent: .select.accent
        }
    }
}

// MARK: - Previews

struct SelectActionTile_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            HStack(spacing: Spacing.s8) {
                SelectActionTile(title: "Написать", icon: .chatCircleText, kind: .prominent) { }
                SelectActionTile(title: "Пожаловаться", icon: .flag) { }
                SelectActionTile(title: "Заблокировать", icon: .prohibit, kind: .danger) { }
            }
            HStack(spacing: Spacing.s8) {
                SelectActionTile(title: "Написать", icon: .chatCircleText, kind: .prominent) { }
                    .disabled(true)
                SelectActionTile(title: "Пожаловаться", icon: .flag) { }
                SelectActionTile(title: "Разблокировать", icon: .lockSimpleOpen, kind: .accent) { }
            }
        }
        .padding(Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
