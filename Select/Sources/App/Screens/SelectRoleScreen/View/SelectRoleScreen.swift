//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// «Кто вы?»: Модель, Менеджер or Админ.
struct SelectRoleScreen: View {
    @Bindable var context: SelectRoleScreenViewModel.Context
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s12) {
                VStack(alignment: .leading, spacing: Spacing.s8) {
                    Text(SL10n.screenSelectRoleTitle)
                        .font(.select.titleLarge)
                        .foregroundStyle(.select.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(SL10n.screenSelectRoleMessage)
                        .font(.select.body)
                        .foregroundStyle(.select.textSecondary)
                }
                .padding(.horizontal, Spacing.s8)
                .padding(.bottom, Spacing.s8)
                
                ForEach(SelectSelfAssignedRole.allCases, id: \.self) { role in
                    SelectRoleCard(role: role, isSelected: context.role == role) {
                        context.role = role
                    }
                }
                
                // Pinned, the button would cover the roles at accessibility sizes.
                if dynamicTypeSize.isAccessibilitySize {
                    continueButton
                        .padding(.top, Spacing.s12)
                }
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.top, Spacing.s8)
            .padding(.bottom, Spacing.s16)
        }
        .scrollBounceBehavior(.basedOnSize)
        .selectBottomBar(isPresented: !dynamicTypeSize.isAccessibilitySize, background: .select.bgScreen) { continueButton }
        .background(Color.select.bgScreen)
        .navigationBarBackButtonHidden()
        .toolbarVisibility(.hidden, for: .navigationBar)
    }
    
    private var continueButton: some View {
        Button(SL10n.actionSelectContinue) {
            context.send(viewAction: .continue)
        }
        .buttonStyle(.select(fillsWidth: true))
        .disabled(!context.viewState.canContinue)
        .accessibilityIdentifier(SelectA11yIdentifiers.roleContinue)
    }
}

/// One of the roles; at accessibility sizes the text goes below the icon and the mark, where its words fit.
private struct SelectRoleCard: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let role: SelectSelfAssignedRole
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Group {
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: Spacing.s12) {
                        HStack(spacing: 0) {
                            icon
                            Spacer()
                            SelectRadioMark(isSelected: isSelected)
                        }
                        texts
                    }
                } else {
                    HStack(spacing: Spacing.s14) {
                        icon
                        texts
                        SelectRadioMark(isSelected: isSelected)
                    }
                }
            }
            .padding(Spacing.s16)
            .selectCard(fill: isSelected ? .select.accentSubtle : .select.bgGrouped)
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                        .strokeBorder(.select.accent, lineWidth: 2)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(SelectA11yIdentifiers.role(role.rawValue))
    }
    
    private var icon: some View {
        SelectIconTile(role.icon, tint: role.tint, size: 48)
    }
    
    private var texts: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            Text(role.title)
                .font(.select.bodyEmphasis)
                .foregroundStyle(.select.textPrimary)
            Text(role.summary)
                .font(.select.bodySecondary)
                .foregroundStyle(.select.textSecondary)
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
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
