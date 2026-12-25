//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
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
        
        let roots = SelectTabRoots(chats: chats, settings: settings, context: context, runtime: runtime)
        tabCoordinator.setTabs(roots.updateTabs(for: context.role.value), animated: false)
        runtime.roleObserver = context.role
            .removeDuplicates()
            .dropFirst()
            .sink { [weak tabCoordinator] role in
                guard let tabCoordinator else { return }
                let selectedTab = tabCoordinator.selectedTab
                let tabs = roots.updateTabs(for: role)
                tabCoordinator.setTabs(tabs, animated: false)
                // `setTabs` selects the first tab.
                if tabs.contains(where: { $0.details.tag == selectedTab }) {
                    tabCoordinator.selectedTab = selectedTab
                }
            }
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

/// The roots of the Select tabs: a role change keeps the ones that stay, with their state.
final class SelectTabRoots {
    typealias Tab = NavigationTabCoordinator<UserSessionFlowCoordinator.HomeTab>.Tab
    typealias TabDetails = NavigationTabCoordinator<UserSessionFlowCoordinator.HomeTab>.TabDetails
    
    private let context: SelectSessionContext
    private let runtime: SelectRuntime
    private var tabs: [SelectTabKind: Tab]
    private var canCreateGroups: Bool?
    
    /// `chats` is the upstream tab: its details carry the split view and the unread badge, so the Select ones follow them.
    init(chats: Tab, settings: NavigationStackCoordinator, context: SelectSessionContext, runtime: SelectRuntime) {
        self.context = context
        self.runtime = runtime
        
        let chatsDetails = SelectTabKind.chats.makeDetails()
        chatsDetails.navigationSplitCoordinator = chats.details.navigationSplitCoordinator
        tabs = [.chats: .init(coordinator: chats.coordinator, details: chatsDetails, dismissalCallback: chats.dismissalCallback),
                .settings: .init(coordinator: settings, details: SelectTabKind.settings.makeDetails())]
        Self.mirrorBadge(of: chats.details, to: chatsDetails)
    }
    
    func updateTabs(for role: SelectPlatformRole) -> [Tab] {
        let kinds = SelectTabKind.kinds(for: role)
        // The tab coordinator tears down a tab it no longer shows: it's made again when it returns.
        tabs = tabs.filter { kinds.contains($0.key) }
        
        let canCreateGroups = SelectGroupsTab.canCreateGroups(role)
        if self.canCreateGroups != canCreateGroups {
            // The catalogue gets «Создать группу» when it's made.
            tabs[.groups] = nil
            self.canCreateGroups = canCreateGroups
        }
        
        return kinds.compactMap { kind in
            if tabs[kind] == nil {
                tabs[kind] = makeRoot(of: kind, role: role).map { .init(coordinator: $0, details: kind.makeDetails()) }
            }
            return tabs[kind]
        }
    }
    
    /// `nil` for the tabs that come from upstream and stay for the whole session.
    private func makeRoot(of kind: SelectTabKind, role: SelectPlatformRole) -> NavigationStackCoordinator? {
        switch kind {
        case .groups: SelectGroupsTab.makeRoot(runtime: runtime, context: context, role: role)
        case .myGroups: SelectGroupsTab.makeMyGroupsRoot(runtime: runtime, context: context)
        case .management: SelectManagementTab.makeRoot(context: context)
        case .chats, .settings: nil
        }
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
