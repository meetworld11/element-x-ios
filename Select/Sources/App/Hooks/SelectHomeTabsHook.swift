//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The Select tabs: Чаты, Группы, Настройки; an admin also gets «Мои группы», a superuser «Управление».
///
/// The role comes from the cache synchronously, so the tabs are right from the first frame.
struct SelectHomeTabsHook: HomeTabsHookProtocol {
    typealias HomeTab = UserSessionFlowCoordinator.HomeTab
    typealias Tab = NavigationTabCoordinator<HomeTab>.Tab
    
    let runtime: SelectRuntime
    
    func configure(_ tabCoordinator: NavigationTabCoordinator<HomeTab>,
                   defaults: [Tab],
                   makeSettingsTab: @escaping @MainActor () -> NavigationStackCoordinator?,
                   openRoute: @escaping @MainActor (AppRoute) -> Void) {
        guard let context = runtime.sessionContext,
              let chats = defaults.first(where: { $0.details.tag == .chats }),
              let settings = makeSettingsTab() else {
            MXLog.error("The Select tabs need a session, the chats tab and the settings flow; showing the upstream tabs.")
            tabCoordinator.setTabs(defaults)
            return
        }
        
        // Once per session: `setTabs` tears down the tabs it replaces, the chats tab included, so a role
        // change shows at the next session start (the role cache is updated right away).
        let roots = SelectTabRoots(chats: chats, settings: settings, context: context, runtime: runtime)
        tabCoordinator.setTabs(roots.tabs(for: context.role.value), animated: false)
        runtime.selectTab = { [weak tabCoordinator] kind in
            tabCoordinator?.selectedTab = kind.tag
        }
        runtime.openRoute = openRoute
    }
}

/// A Select tab.
enum SelectTabKind: CaseIterable {
    case chats
    case groups
    case myGroups
    case management
    case settings
    
    /// The tabs of a role, in the order of the tab bar (Figma `Tab bar`, 2016:88).
    static func kinds(for role: SelectPlatformRole) -> [SelectTabKind] {
        switch role {
        case .model, .manager: [.chats, .groups, .settings]
        case .admin: [.chats, .groups, .myGroups, .settings]
        case .superuser: [.chats, .groups, .management, .settings]
        }
    }
    
    var tag: UserSessionFlowCoordinator.HomeTab {
        switch self {
        case .chats: .chats
        case .groups: .custom("groups")
        case .myGroups: .custom("myGroups")
        case .management: .custom("management")
        case .settings: .custom("settings")
        }
    }
    
    /// Compound icons: the upstream tab bar draws `CompoundIcon`s, not the Phosphor icons of Figma.
    func makeDetails() -> NavigationTabCoordinator<UserSessionFlowCoordinator.HomeTab>.TabDetails {
        switch self {
        case .chats:
            .init(tag: tag, title: SL10n.screenSelectTabChats, icon: \.chat, selectedIcon: \.chatSolid, accessibilityIdentifier: SelectA11yIdentifiers.tabChats)
        case .groups:
            .init(tag: tag, title: SL10n.screenSelectTabGroups, icon: \.space, selectedIcon: \.spaceSolid, accessibilityIdentifier: SelectA11yIdentifiers.tabGroups)
        case .myGroups:
            .init(tag: tag, title: SL10n.screenSelectTabMyGroups, icon: \.listBulleted, selectedIcon: \.listBulleted, accessibilityIdentifier: SelectA11yIdentifiers.tabMyGroups)
        case .management:
            .init(tag: tag, title: SL10n.screenSelectTabManagement, icon: \.admin, selectedIcon: \.admin, accessibilityIdentifier: SelectA11yIdentifiers.tabManagement)
        case .settings:
            .init(tag: tag, title: SL10n.screenSelectTabSettings, icon: \.settings, selectedIcon: \.settingsSolid, accessibilityIdentifier: SelectA11yIdentifiers.tabSettings)
        }
    }
}

/// The roots of the Select tabs, built once per session so a role change keeps their state.
@MainActor
struct SelectTabRoots {
    typealias Tab = NavigationTabCoordinator<UserSessionFlowCoordinator.HomeTab>.Tab
    
    private let tabs: [SelectTabKind: Tab]
    
    /// `chats` is the upstream tab: its details carry the split view and the unread badge.
    init(chats: Tab, settings: NavigationStackCoordinator, context: SelectSessionContext, runtime: SelectRuntime) {
        tabs = [.chats: chats,
                .groups: .init(coordinator: SelectGroupsTab.makeRoot(runtime: runtime, context: context), details: SelectTabKind.groups.makeDetails()),
                .myGroups: .init(coordinator: SelectGroupsTab.makeMyGroupsRoot(runtime: runtime, context: context), details: SelectTabKind.myGroups.makeDetails()),
                .management: .init(coordinator: SelectManagementTab.makeRoot(context: context), details: SelectTabKind.management.makeDetails()),
                .settings: .init(coordinator: settings, details: SelectTabKind.settings.makeDetails())]
    }
    
    func tabs(for role: SelectPlatformRole) -> [Tab] {
        SelectTabKind.kinds(for: role).compactMap { tabs[$0] }
    }
}
