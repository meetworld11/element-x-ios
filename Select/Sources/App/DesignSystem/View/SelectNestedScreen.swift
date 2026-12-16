//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A screen opened from a tab's root (Figma «Пользователи и роли» 1:1311, «Мои запросы» 2004:208): a plain
/// `bg/screen` bar with the name of the place it goes back to, the title over the content, cards on `bg/secondary`.
struct SelectNestedScreen<Content: View>: View {
    /// Where the screen was opened from, next to the back button.
    var parentTitle: String?
    let title: String
    @ViewBuilder let content: Content
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s12) {
                SelectScreenTitle(title: title)
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s16)
        }
        .background(Color.select.bgSecondary.ignoresSafeArea())
        .selectPlainNavigationBar()
        .toolbar {
            if let parentTitle {
                SelectLeadingToolbarItem {
                    Text(parentTitle)
                        .font(.select.bodyEmphasis)
                        .foregroundStyle(.select.textPrimary)
                        .fixedSize()
                        // The back button says where it goes.
                        .accessibilityHidden(true)
                }
            }
        }
    }
}

/// The title of a nested screen, a group or a person: 28 pt, smaller than the root screens' one.
struct SelectScreenTitle: View {
    let title: String
    
    var body: some View {
        Text(title)
            .font(.select.titleScreen)
            .foregroundStyle(.select.textPrimary)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Content next to the back button, without the glass the system puts under toolbar items.
struct SelectLeadingToolbarItem<Content: View>: ToolbarContent {
    @ViewBuilder let content: Content
    
    var body: some ToolbarContent {
        if #available(iOS 26.0, *) {
            ToolbarItem(placement: .topBarLeading) { content }
                .sharedBackgroundVisibility(.hidden)
        } else {
            ToolbarItem(placement: .topBarLeading) { content }
        }
    }
}

extension View {
    /// The bar of a screen whose content isn't on `bg/screen`: the `bg/screen` colour with a divider below.
    func selectPlainNavigationBar() -> some View {
        navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.select.bgScreen, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .overlay(alignment: .top) { SelectDivider() }
    }
    
    /// Buttons pinned below the content: `bg/screen` with a divider on top (Figma «Создание группы» 1:1132).
    ///
    /// Hide it with `isPresented`, not by dropping the modifier: the content would start over, scrolled to the top.
    func selectBottomBar(isPresented: Bool = true, @ViewBuilder _ buttons: () -> some View) -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            if isPresented {
                VStack(spacing: Spacing.s12, content: buttons)
                    .padding(.horizontal, Spacing.s16)
                    .padding(.vertical, Spacing.s12)
                    .frame(maxWidth: .infinity)
                    .background(Color.select.bgScreen.ignoresSafeArea(edges: .bottom))
                    .overlay(alignment: .top) { SelectDivider() }
            }
        }
    }
}

/// A text button of a toolbar or a sheet header in the accent, e.g. «Готово», «Отмена».
struct SelectHeaderButton: View {
    let title: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.select.body)
                .foregroundStyle(.select.accent)
        }
    }
}

// MARK: - Previews

struct SelectNestedScreen_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        NavigationStack {
            SelectNestedScreen(parentTitle: "Управление", title: "Настройки платформы") {
                SelectSectionHeader(title: "Города")
                VStack(spacing: 0) {
                    SelectListRow(title: "Москва", accessory: .detail("12 групп"))
                    SelectListRow(title: "Лондон", accessory: .detail("5 групп"))
                }
                .selectCard()
            }
            .selectBottomBar {
                Button("Сохранить") { }
                    .buttonStyle(.select(fillsWidth: true))
            }
        }
    }
}
