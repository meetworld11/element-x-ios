//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Compound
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
        runtime.createGroup = { [weak split = chats.details.navigationSplitCoordinator, weak runtime = runtime] in
            guard let runtime else { return }
            SelectGroupsTab.presentCreateGroup(runtime: runtime, context: context) { split?.setFullScreenCoverCoordinator($0) }
        }
        runtime.openMyRequests = { [weak settings, weak runtime = runtime] in
            guard let runtime else { return }
            settings?.push(SelectGroupsTab.makeMyRequests(runtime: runtime, context: context))
        }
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
    
    /// The upstream tab bar takes key paths of `CompoundIcons`: the Phosphor icons are added to it below.
    func makeDetails() -> NavigationTabCoordinator<UserSessionFlowCoordinator.HomeTab>.TabDetails {
        switch self {
        case .chats:
            .init(tag: tag, title: SL10n.screenSelectTabChats, icon: \.selectChats, selectedIcon: \.selectChatsFill, accessibilityIdentifier: SelectA11yIdentifiers.tabChats)
        case .groups:
            .init(tag: tag, title: SL10n.screenSelectTabGroups, icon: \.selectGroups, selectedIcon: \.selectGroupsFill, accessibilityIdentifier: SelectA11yIdentifiers.tabGroups)
        case .myGroups:
            .init(tag: tag, title: SL10n.screenSelectTabMyGroups, icon: \.selectMyGroups, selectedIcon: \.selectMyGroupsFill, accessibilityIdentifier: SelectA11yIdentifiers.tabMyGroups)
        case .management:
            .init(tag: tag, title: SL10n.screenSelectTabManagement, icon: \.selectManagement, selectedIcon: \.selectManagementFill, accessibilityIdentifier: SelectA11yIdentifiers.tabManagement)
        case .settings:
            .init(tag: tag, title: SL10n.screenSelectTabSettings, icon: \.selectSettings, selectedIcon: \.selectSettingsFill, accessibilityIdentifier: SelectA11yIdentifiers.tabSettings)
        }
    }
}

/// The tab icons: Regular, and Fill for the selected tab (Figma 1:191, 1:1013, 1:1225, 1:1589).
private extension CompoundIcons {
    var selectChats: Image {
        SelectIcon.chatsCircle.tabImage
    }
    
    var selectChatsFill: Image {
        SelectIcon.chatsCircleFill.tabImage
    }
    
    var selectGroups: Image {
        SelectIcon.houseLine.tabImage
    }
    
    var selectGroupsFill: Image {
        SelectIcon.houseLineFill.tabImage
    }
    
    var selectMyGroups: Image {
        SelectIcon.storefront.tabImage
    }
    
    var selectMyGroupsFill: Image {
        SelectIcon.storefrontFill.tabImage
    }
    
    var selectManagement: Image {
        SelectIcon.squaresFour.tabImage
    }
    
    var selectManagementFill: Image {
        SelectIcon.squaresFourFill.tabImage
    }
    
    var selectSettings: Image {
        SelectIcon.gearSix.tabImage
    }
    
    var selectSettingsFill: Image {
        SelectIcon.gearSixFill.tabImage
    }
}

/// The roots of the Select tabs, built once per session so a role change keeps their state.
@MainActor
struct SelectTabRoots {
    typealias Tab = NavigationTabCoordinator<UserSessionFlowCoordinator.HomeTab>.Tab
    typealias TabDetails = NavigationTabCoordinator<UserSessionFlowCoordinator.HomeTab>.TabDetails
    
    private let tabs: [SelectTabKind: Tab]
    
    /// `chats` is the upstream tab: its details carry the split view and the unread badge, so the Select ones follow them.
    init(chats: Tab, settings: NavigationStackCoordinator, context: SelectSessionContext, runtime: SelectRuntime) {
        let chatsDetails = SelectTabKind.chats.makeDetails()
        chatsDetails.navigationSplitCoordinator = chats.details.navigationSplitCoordinator
        Self.mirrorBadge(of: chats.details, to: chatsDetails)
        
        tabs = [.chats: .init(coordinator: chats.coordinator, details: chatsDetails, dismissalCallback: chats.dismissalCallback),
                .groups: .init(coordinator: SelectGroupsTab.makeRoot(runtime: runtime, context: context), details: SelectTabKind.groups.makeDetails()),
                .myGroups: .init(coordinator: SelectGroupsTab.makeMyGroupsRoot(runtime: runtime, context: context), details: SelectTabKind.myGroups.makeDetails()),
                .management: .init(coordinator: SelectManagementTab.makeRoot(context: context), details: SelectTabKind.management.makeDetails()),
                .settings: .init(coordinator: settings, details: SelectTabKind.settings.makeDetails())]
    }
    
    func tabs(for role: SelectPlatformRole) -> [Tab] {
        SelectTabKind.kinds(for: role).compactMap { tabs[$0] }
    }
    
    /// Upstream keeps updating the badge of its own details, whose icon can't be changed.
    private static func mirrorBadge(of source: TabDetails, to target: TabDetails) {
        target.badgeCount = withObservationTracking {
            source.badgeCount
        } onChange: { [weak source, weak target] in
            // Called before the new value is set.
            Task { @MainActor [weak source, weak target] in
                guard let source, let target else { return }
                mirrorBadge(of: source, to: target)
            }
        }
    }
}

private extension SelectIcon {
    /// 24 pt, as upstream's Compound tab icons; drawn once, the tab bar asks again on every change of a badge.
    var tabImage: Image {
        if let cached = Self.tabImages[self] {
            return cached
        }
        let tabImage = uiImage(size: 24).map { Image(uiImage: $0) } ?? image
        Self.tabImages[self] = tabImage
        return tabImage
    }
    
    private static var tabImages: [SelectIcon: Image] = [:]
}
