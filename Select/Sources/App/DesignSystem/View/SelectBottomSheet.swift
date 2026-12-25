//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The bottom sheet (Figma `Bottom sheet`, 2016:101): the title, the explanation, then a form or the actions.
/// A dangerous action uses the danger button, cancel the text or secondary one. Shown with `selectSheet`.
struct SelectBottomSheet<Content: View>: View {
    @Environment(\.isAboveHomeIndicator) private var isAboveHomeIndicator
    
    let title: String
    var message: String?
    /// A warning over a centred title (Figma «Настройки: выход без ключа» 1:3636).
    var icon: SelectIcon?
    /// Centres the title and the message (Figma «Профиль: подтверждение блокировки» 1:3781).
    var isCentered = false
    /// `titleSection` over a form (Figma 1:880, 1:1311, 1:3906), `bodyEmphasis` in «Отклонить запрос» (1:4220).
    var titleFont: Font = .select.titleSheet
    /// `body` in «Покинуть группу?» (Figma 1:3291).
    var messageFont: Font = .select.bodySecondary
    /// More space under the title in «Выход без ключа» (Figma 1:3636).
    var messageTopPadding: CGFloat = 0
    /// 16 pt in the sheets of cities and of a group's management (Figma 1:4559, 1:4220, 1:5209).
    var horizontalPadding: CGFloat = Spacing.s20
    /// A form on `bg/grouped`: a small centred title between `cancel` and `confirm`, as in the system sheets. Give `selectSheet` the same background.
    var isForm = false
    var cancel: (() -> Void)?
    var confirm: SelectSheetBar.Action?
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
            
            if isForm {
                SelectSheetBar(title: title, cancel: cancel, confirm: confirm)
                if let message {
                    Text(message)
                        .font(.select.bodySecondary)
                        .foregroundStyle(.select.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, Spacing.s16)
                }
            } else {
                header
            }
            
            content
        }
        .padding(.horizontal, isForm ? Spacing.s16 : horizontalPadding)
        .padding(.top, Spacing.s8)
        .padding(.bottom, isAboveHomeIndicator ? 0 : Spacing.s16)
        .background(isForm ? Color.select.bgGrouped : .select.bgCard,
                    in: UnevenRoundedRectangle(cornerRadii: .init(topLeading: Radius.sheet, topTrailing: Radius.sheet), style: .continuous))
    }
    
    private var header: some View {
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
    }
}

/// The header of a form in a sheet: «Отмена», the title in the middle and the button that applies the form.
struct SelectSheetBar: View {
    struct Action {
        let title: String
        var isEnabled = true
        var accessibilityIdentifier = ""
        let perform: () -> Void
    }
    
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let title: String
    var cancel: (() -> Void)?
    var confirm: Action?
    
    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: Spacing.s16) {
                HStack(spacing: 0) {
                    cancelButton
                    Spacer(minLength: Spacing.s8)
                    confirmButton
                }
                titleView
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            ZStack {
                titleView
                    // Clear of the buttons.
                    .containerRelativeFrame(.horizontal) { width, _ in width * 0.52 }
                HStack(spacing: 0) {
                    cancelButton
                    Spacer(minLength: 0)
                    confirmButton
                }
            }
            .frame(minHeight: 28)
        }
    }
    
    private var titleView: some View {
        Text(title)
            .font(.select.bodyEmphasis)
            .foregroundStyle(.select.textPrimary)
            .multilineTextAlignment(.center)
            .accessibilityAddTraits(.isHeader)
    }
    
    @ViewBuilder
    private var cancelButton: some View {
        if let cancel {
            SelectHeaderButton(title: SL10n.actionSelectCancel, action: cancel)
        }
    }
    
    @ViewBuilder
    private var confirmButton: some View {
        if let confirm {
            SelectHeaderButton(title: confirm.title, font: .select.bodyEmphasis, action: confirm.perform)
                .disabled(!confirm.isEnabled)
                .accessibilityIdentifier(confirm.accessibilityIdentifier)
        }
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
        
        OnScrim {
            let add = SelectSheetBar.Action(title: "Добавить", isEnabled: false) { }
            SelectBottomSheet(title: "Новый город", isForm: true, cancel: add.perform, confirm: add) {
                SelectListRow(title: "Показывать в каталоге", accessory: .toggle(.constant(true)))
                    .selectCard()
            }
        }
        .previewLayout(.sizeThatFits)
        .previewDisplayName("Form")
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
