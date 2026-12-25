//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A tappable option of a choice screen: an icon on a tinted square, a title and an optional subtitle in a card
/// (Figma «Подтвердите это устройство» 1:2314, «Ключ восстановления: …» 2041:32, 2041:58).
struct SelectOptionCard: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let icon: SelectIcon
    var tint = SelectTint.green
    let title: String
    var subtitle: String?
    let action: () -> Void
    
    var body: some View {
        // Next to the icon the words of the title don't fit at the accessibility sizes.
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s12)) : AnyLayout(HStackLayout(spacing: Spacing.s16))
        Button(action: action) {
            layout {
                SelectIconTile(icon, tint: tint, size: 36)
                VStack(alignment: .leading, spacing: Spacing.s2) {
                    Text(title)
                        .font(.select.bodyEmphasis)
                        .foregroundStyle(.select.textPrimary)
                    if let subtitle {
                        Text(subtitle)
                            .font(.select.bodySecondary)
                            .foregroundStyle(.select.textSecondary)
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                SelectIconView(.caretRight, size: 16)
                    .foregroundStyle(.select.textSecondary)
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s12)
            .frame(minHeight: 64)
            .selectCard(fill: .select.bgGrouped)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// A screen with a large leading title and a message, content below and buttons at the bottom
/// (Figma «Подтвердите это устройство», «Введите ключ восстановления», «Сверьте код»).
struct SelectTitledLayout<Content: View, Buttons: View>: View {
    @State private var isAboveHomeIndicator = true
    
    let title: String
    var message: String?
    /// 24 pt on the screens with a code or a key to type (Figma 1:2340, 2041:84).
    var horizontalPadding: CGFloat = Spacing.s20
    /// The gap above the title, below the navigation bar.
    var topPadding: CGFloat = Spacing.s16
    /// The gap between the message and the content.
    var contentSpacing: CGFloat = Spacing.s32
    @ViewBuilder var content: Content
    @ViewBuilder var buttons: Buttons
    
    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: contentSpacing) {
                    VStack(alignment: .leading, spacing: Spacing.s12) {
                        Text(title)
                            .font(.select.titleLarge)
                            .foregroundStyle(.select.textPrimary)
                            .accessibilityAddTraits(.isHeader)
                        if let message {
                            Text(message)
                                .font(.select.body)
                                .lineSpacing(Spacing.s2)
                                .foregroundStyle(.select.textSecondary)
                        }
                    }
                    VStack(alignment: .leading, spacing: Spacing.s24) {
                        content
                        // Pinned, the buttons would cover the content at accessibility sizes: the emojis to compare, the key to write down.
                        SelectTextSizeGate(.accessibility) {
                            buttonStack
                                .padding(.bottom, Spacing.s16)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, horizontalPadding)
                .padding(.top, topPadding)
            }
            .scrollBounceBehavior(.basedOnSize)
            
            SelectTextSizeGate(.regular) {
                buttonStack
                    .padding(.horizontal, horizontalPadding)
                    .padding(.bottom, isAboveHomeIndicator ? 0 : Spacing.s16)
            }
        }
        .selectReadHomeIndicator($isAboveHomeIndicator)
        .background(Color.select.bgScreen)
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

struct SelectTitledLayout_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        SelectTitledLayout(title: "Подтвердите это устройство",
                           message: "Подтвердите вход с другого вашего устройства или ключом восстановления.") {
            VStack(spacing: Spacing.s12) {
                SelectOptionCard(icon: .deviceMobile, title: "Открыть на другом устройстве", subtitle: "Появится запрос в Select") { }
                SelectOptionCard(icon: .key, title: "Ввести ключ восстановления") { }
            }
        } buttons: {
            Button("Нет доступа? Сбросить ключи") { }
                .buttonStyle(.select(.text, fillsWidth: true))
        }
    }
}
