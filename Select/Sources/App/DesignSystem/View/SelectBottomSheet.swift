//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The bottom sheet (Figma `Bottom sheet`, 2016:101): the title, the explanation, then a form or the actions.
/// A dangerous action uses the danger button, cancel the text or secondary one. Shown with `selectBottomSheet`.
struct SelectBottomSheet<Content: View>: View {
    @Environment(\.isAboveHomeIndicator) private var isAboveHomeIndicator
    
    let title: String
    var message: String?
    /// A warning over a centred title (Figma «Настройки: выход без ключа» 1:3636).
    var icon: SelectIcon?
    /// Centres the title and the message (Figma «Профиль: подтверждение блокировки» 1:3781).
    var isCentered = false
    /// `titleSection` over a form (Figma 1:880, 1:1311, 1:3906), `bodyEmphasis` in «Отклонить заявку» (1:4220).
    var titleFont: Font = .select.titleSheet
    /// `body` in «Покинуть группу?» (Figma 1:3291).
    var messageFont: Font = .select.bodySecondary
    /// More space under the title in «Выход без ключа» (Figma 1:3636).
    var messageTopPadding: CGFloat = 0
    /// 16 pt in the sheets of cities and of a group's management (Figma 1:4559, 1:4220, 1:5209).
    var horizontalPadding: CGFloat = Spacing.s20
    @ViewBuilder let content: Content
    
    private var isHeaderCentered: Bool {
        isCentered || icon != nil
    }
    
    var body: some View {
        VStack(spacing: Spacing.s16) {
            Capsule(style: .circular)
                .fill(.select.borderDivider)
                .frame(width: 40, height: 6)
                .accessibilityHidden(true)
            
            VStack(alignment: isHeaderCentered ? .center : .leading, spacing: Spacing.s8) {
                if let icon {
                    SelectIconBackdrop(icon, size: 56, color: .select.danger, fill: .select.danger.opacity(0.1))
                        .padding(.bottom, Spacing.s4)
                }
                Text(title)
                    .font(titleFont)
                    .foregroundStyle(.select.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                if let message {
                    Text(message)
                        .font(messageFont)
                        .lineSpacing(Spacing.s2)
                        .foregroundStyle(.select.textSecondary)
                        .padding(.top, messageTopPadding)
                }
            }
            .multilineTextAlignment(isHeaderCentered ? .center : .leading)
            .frame(maxWidth: .infinity, alignment: isHeaderCentered ? .center : .leading)
            
            content
        }
        .padding(.horizontal, horizontalPadding)
        .padding(.top, Spacing.s8)
        .padding(.bottom, isAboveHomeIndicator ? 0 : Spacing.s16)
        .background(.select.bgCard,
                    in: UnevenRoundedRectangle(cornerRadii: .init(topLeading: Radius.sheet, topTrailing: Radius.sheet), style: .continuous))
    }
}

private extension EnvironmentValues {
    /// Set by the presentation of a `SelectBottomSheet`: the safe area is then enough space below its content.
    @Entry var isAboveHomeIndicator = false
}

extension View {
    /// Presents a `SelectBottomSheet` as tall as its content; a taller one than the screen scrolls.
    func selectBottomSheet(isPresented: Binding<Bool>, @ViewBuilder content: @escaping () -> some View) -> some View {
        sheet(isPresented: isPresented) {
            content().modifier(SelectBottomSheetPresentation())
        }
    }
    
    /// Presents a `SelectBottomSheet` for `item`.
    func selectBottomSheet<Item: Identifiable>(item: Binding<Item?>, @ViewBuilder content: @escaping (Item) -> some View) -> some View {
        sheet(item: item) { item in
            content(item).modifier(SelectBottomSheetPresentation())
        }
    }
}

/// Sizes the sheet to its content.
struct SelectBottomSheetPresentation: ViewModifier {
    @State private var height: CGFloat = 320
    @State private var isAboveHomeIndicator = true
    
    func body(content: Content) -> some View {
        ScrollView {
            content
                .environment(\.isAboveHomeIndicator, isAboveHomeIndicator)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .selectReadHomeIndicator($isAboveHomeIndicator)
        .presentationDetents([.height(height)])
        .presentationDragIndicator(.hidden)
        .presentationCornerRadius(Radius.sheet)
        .presentationBackground(Color.select.bgCard)
    }
}

// MARK: - Previews

struct SelectBottomSheet_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        OnScrim {
            SelectBottomSheet(title: "Покинуть группу?",
                              message: "Вы перестанете видеть сообщения. Вернуться можно из каталога групп.",
                              messageFont: .select.body) {
                VStack(spacing: Spacing.s8) {
                    Button("Покинуть") { }
                        .buttonStyle(.select(.danger, fillsWidth: true))
                    Button("Отмена") { }
                        .buttonStyle(.select(.secondary, fillsWidth: true))
                }
            }
        }
        .previewLayout(.sizeThatFits)
        .previewDisplayName("Leading")
        
        OnScrim {
            SelectBottomSheet(title: "Заблокировать Ольгу Соколову?",
                              message: "Она не сможет писать вам и видеть ваш профиль. Переписка сохранится",
                              isCentered: true) {
                VStack(spacing: Spacing.s8) {
                    Button("Заблокировать") { }
                        .buttonStyle(.select(.danger, size: .medium, fillsWidth: true))
                    Button("Отмена") { }
                        .buttonStyle(.select(.secondary, size: .medium, fillsWidth: true))
                }
            }
        }
        .previewLayout(.sizeThatFits)
        .previewDisplayName("Centred")
        
        OnScrim {
            SelectBottomSheet(title: "Выйти из аккаунта?",
                              message: "Ключ восстановления не сохранён. Без него на новом телефоне не будет старой переписки.",
                              icon: .warning,
                              messageTopPadding: Spacing.s4,
                              horizontalPadding: Spacing.s16) {
                VStack(spacing: Spacing.s8) {
                    Button("Сохранить ключ") { }
                        .buttonStyle(.select(fillsWidth: true))
                    Button("Выйти без ключа") { }
                        .buttonStyle(.select(.dangerText, fillsWidth: true))
                    Button("Отмена") { }
                        .buttonStyle(.select(.secondary, fillsWidth: true))
                }
            }
        }
        .previewLayout(.sizeThatFits)
        .previewDisplayName("Warning")
    }
    
    private struct OnScrim<Sheet: View>: View {
        @ViewBuilder let sheet: Sheet
        
        var body: some View {
            sheet
                .padding(.top, Spacing.s32)
                .background(Color.select.overlayScrim)
        }
    }
}
