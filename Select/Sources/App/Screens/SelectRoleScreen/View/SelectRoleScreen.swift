//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// «Кто вы?» (Figma 1:2270): Модель, Менеджер or Админ.
struct SelectRoleScreen: View {
    @Bindable var context: SelectRoleScreenViewModel.Context
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var isAboveHomeIndicator = true
    
    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s12) {
                    Text(SL10n.screenSelectRoleTitle)
                        .font(.select.titleLarge)
                        .foregroundStyle(.select.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(SL10n.screenSelectRoleMessage)
                        .font(.select.body)
                        .foregroundStyle(.select.textSecondary)
                        .padding(.bottom, dynamicTypeSize.isAccessibilitySize ? Spacing.s8 : Spacing.s20)
                    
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
                .padding(.horizontal, Spacing.s20)
                .padding(.bottom, Spacing.s16)
            }
            .scrollBounceBehavior(.basedOnSize)
            
            if !dynamicTypeSize.isAccessibilitySize {
                continueButton
                    .padding(.horizontal, Spacing.s20)
                    .padding(.bottom, isAboveHomeIndicator ? 0 : Spacing.s16)
            }
        }
        .selectReadHomeIndicator($isAboveHomeIndicator)
        .background(Color.select.bgScreen.ignoresSafeArea())
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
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
                            SelectCheckmark(isChecked: isSelected)
                        }
                        texts
                    }
                } else {
                    HStack(spacing: Spacing.s16) {
                        icon
                        texts
                        SelectCheckmark(isChecked: isSelected)
                    }
                }
            }
            .padding(Spacing.s16)
            // Half of `accent/subtle`, so that the circle of the icon stays visible.
            .background(isSelected ? Color.select.accent.opacity(0.05) : .clear)
            .selectCard(border: isSelected ? Color.select.accent : .select.borderDivider, lineWidth: 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(SelectA11yIdentifiers.role(role.rawValue))
    }
    
    private var icon: some View {
        SelectIconBackdrop(role.icon, size: 48, fill: .select.bgSecondary)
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
