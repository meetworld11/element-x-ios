//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The bottom tab bar (Figma `Tab bar`, 2016:88; 1:191, 1:1013, 1:1225, dark 1:332); the active tab is in the accent with a filled icon.
///
/// The app's tabs are the system bar with the same icons and colours (`SelectHomeTabsHook`, `SelectTheme`).
/// The set of tabs depends on the role: users get Chats, Groups and Settings, admins also My groups
/// with the join request counter, superusers also Management.
struct SelectTabBar<ID: Hashable>: View {
    struct Item {
        let id: ID
        let icon: SelectIcon
        let selectedIcon: SelectIcon
        let title: String
        var badgeCount = 0
    }
    
    let items: [Item]
    @Binding var selection: ID
    
    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(items, id: \.id) { item in
                tab(item)
            }
        }
        .padding(.top, Spacing.s8)
        .frame(maxWidth: .infinity)
        // As the system tab bar, which shows a large title on a long press instead.
        .dynamicTypeSize(...DynamicTypeSize.large)
        .background(Color.select.bgScreen.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) {
            Rectangle()
                .fill(.select.borderDivider)
                .frame(height: 1)
        }
    }
    
    private func tab(_ item: Item) -> some View {
        let isSelected = item.id == selection
        return Button {
            selection = item.id
        } label: {
            VStack(spacing: Spacing.s4) {
                SelectIconView(isSelected ? item.selectedIcon : item.icon)
                    .overlay(alignment: .topTrailing) {
                        if item.badgeCount > 0 {
                            SelectCounter(count: item.badgeCount)
                                // Out of the icon's top-trailing corner, so the icon stays visible.
                                .offset(x: Spacing.s12, y: -Spacing.s8)
                        }
                    }
                Text(item.title)
                    .font(.select.captionMedium)
                    .lineLimit(1)
            }
            .foregroundStyle(isSelected ? .select.accent : .select.textSecondary)
            .frame(maxWidth: .infinity)
            .padding(.bottom, Spacing.s8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}

// MARK: - Previews

struct SelectTabBar_Previews: PreviewProvider, TestablePreview {
    static let chats = SelectTabBar<Int>.Item(id: 0, icon: .chatsCircle, selectedIcon: .chatsCircleFill, title: "Чаты")
    static let groups = SelectTabBar<Int>.Item(id: 1, icon: .houseLine, selectedIcon: .houseLineFill, title: "Группы")
    static let myGroups = SelectTabBar<Int>.Item(id: 2, icon: .storefront, selectedIcon: .storefrontFill, title: "Мои группы", badgeCount: 3)
    static let management = SelectTabBar<Int>.Item(id: 3, icon: .squaresFour, selectedIcon: .squaresFourFill, title: "Управление")
    static let settings = SelectTabBar<Int>.Item(id: 4, icon: .gearSix, selectedIcon: .gearSixFill, title: "Настройки")
    
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            SelectTabBar(items: [chats, groups, settings], selection: .constant(0))
            SelectTabBar(items: [chats, groups, myGroups, settings], selection: .constant(1))
            SelectTabBar(items: [chats, groups, management, settings], selection: .constant(3))
        }
        .padding(.vertical, Spacing.s16)
        .background(Color.select.bgTimeline)
        .previewLayout(.sizeThatFits)
    }
}
