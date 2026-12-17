//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A tappable option of a choice screen: an icon in a circle, a title and an optional subtitle in a card
/// (Figma «Подтвердите это устройство» 1:2314, «Ключ восстановления: …» 2041:32, 2041:58).
struct SelectOptionCard: View {
    let icon: SelectIcon
    let title: String
    var subtitle: String?
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.s12) {
                SelectIconView(icon, size: 20)
                    .foregroundStyle(.select.accent)
                    .frame(width: 40, height: 40)
                    .background(.select.bgSecondary, in: Circle())
                VStack(alignment: .leading, spacing: Spacing.s4) {
                    Text(title)
                        .font(.select.bodyEmphasis)
                        .foregroundStyle(.select.textPrimary)
                    if let subtitle {
                        Text(subtitle)
                            .font(.select.caption)
                            .foregroundStyle(.select.textSecondary)
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(Spacing.s16)
            .background(.select.bgCard, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .strokeBorder(Color.select.borderDivider, lineWidth: 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// A screen with a large leading title and a message, content below and buttons at the bottom
/// (Figma «Подтвердите это устройство», «Введите ключ восстановления», «Сверьте код»).
struct SelectTitledLayout<Content: View, Buttons: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let title: String
    var message: String?
    @ViewBuilder var content: Content
    @ViewBuilder var buttons: Buttons
    
    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s24) {
                    VStack(alignment: .leading, spacing: Spacing.s8) {
                        Text(title)
                            .font(.select.titleLarge)
                            .foregroundStyle(.select.textPrimary)
                            .accessibilityAddTraits(.isHeader)
                        if let message {
                            Text(message)
                                .font(.select.bodySecondary)
                                .foregroundStyle(.select.textSecondary)
                        }
                    }
                    content
                    // Pinned, the buttons would cover the content at accessibility sizes: the emojis to compare, the key to write down.
                    if dynamicTypeSize.isAccessibilitySize {
                        buttonStack
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Spacing.s16)
                .padding(.top, Spacing.s16)
                .padding(.bottom, dynamicTypeSize.isAccessibilitySize ? Spacing.s16 : 0)
            }
            .scrollBounceBehavior(.basedOnSize)
            
            if !dynamicTypeSize.isAccessibilitySize {
                buttonStack
                    .padding(.horizontal, Spacing.s16)
                    .padding(.bottom, Spacing.s8)
            }
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
    }
    
    private var buttonStack: some View {
        VStack(spacing: Spacing.s12) {
            buttons
        }
    }
}

// MARK: - Previews

struct SelectOptionCard_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s12) {
            SelectOptionCard(icon: .deviceMobile, title: "Открыть на другом устройстве", subtitle: "Появится запрос в Select") { }
            SelectOptionCard(icon: .key, title: "Ввести ключ восстановления") { }
        }
        .padding(Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
