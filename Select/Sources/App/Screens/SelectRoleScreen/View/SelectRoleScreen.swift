//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// «Кто вы?» (Figma 1:2270): Модель, Менеджер or Админ.
struct SelectRoleScreen: View {
    @Bindable var context: SelectRoleScreenViewModel.Context
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s12) {
                    Text(SL10n.screenSelectRoleTitle)
                        .font(.select.titleLarge)
                        .foregroundStyle(.select.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(SL10n.screenSelectRoleMessage)
                        .font(.select.bodySecondary)
                        .foregroundStyle(.select.textSecondary)
                        .padding(.bottom, Spacing.s12)
                    
                    ForEach(SelectSelfAssignedRole.allCases, id: \.self) { role in
                        card(role)
                    }
                }
                .padding(.horizontal, Spacing.s16)
                .padding(.top, Spacing.s16)
            }
            .scrollBounceBehavior(.basedOnSize)
            
            Button(SL10n.actionSelectContinue) {
                context.send(viewAction: .continue)
            }
            .buttonStyle(.select(fillsWidth: true))
            .disabled(!context.viewState.canContinue)
            .accessibilityIdentifier(SelectA11yIdentifiers.roleContinue)
            .padding(.horizontal, Spacing.s16)
            .padding(.bottom, Spacing.s8)
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
    }
    
    private func card(_ role: SelectSelfAssignedRole) -> some View {
        let isSelected = context.role == role
        return Button {
            context.role = role
        } label: {
            HStack(spacing: Spacing.s12) {
                SelectIconView(role.icon, size: 20)
                    .foregroundStyle(.select.accent)
                    .frame(width: 40, height: 40)
                    .background(.select.bgSecondary, in: Circle())
                VStack(alignment: .leading, spacing: Spacing.s4) {
                    Text(role.title)
                        .font(.select.bodyEmphasis)
                        .foregroundStyle(.select.textPrimary)
                    Text(role.summary)
                        .font(.select.caption)
                        .foregroundStyle(.select.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                SelectRadioMark(isSelected: isSelected)
            }
            .padding(Spacing.s16)
            .background(isSelected ? Color.select.bgSecondary : .select.bgCard,
                        in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .strokeBorder(isSelected ? Color.select.accent : .select.borderDivider, lineWidth: isSelected ? 2 : 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(SelectA11yIdentifiers.role(role.rawValue))
    }
}

// MARK: - Previews

struct SelectRoleScreen_Previews: PreviewProvider, TestablePreview {
    static let emptyViewModel = SelectRoleScreenViewModel(role: nil)
    static let managerViewModel = SelectRoleScreenViewModel(role: .manager)
    
    static var previews: some View {
        NavigationStack { SelectRoleScreen(context: emptyViewModel.context) }
            .previewDisplayName("Empty")
        NavigationStack { SelectRoleScreen(context: managerViewModel.context) }
            .previewDisplayName("Manager")
    }
}
