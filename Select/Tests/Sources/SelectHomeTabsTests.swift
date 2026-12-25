//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
@testable import ElementX
import SwiftUI
import Testing

struct SelectHomeTabsTests {
    typealias HomeTab = UserSessionFlowCoordinator.HomeTab
    typealias TabDetails = NavigationTabCoordinator<HomeTab>.TabDetails
    
    @Test("Each role gets exactly its tabs in the tab bar order",
          arguments: [(SelectPlatformRole.model, [HomeTab.chats, .custom("groups"), .custom("settings")]),
                      (.manager, [.chats, .custom("groups"), .custom("settings")]),
                      (.admin, [.chats, .custom("groups"), .custom("myGroups"), .custom("settings")]),
                      (.superuser, [.chats, .custom("groups"), .custom("management"), .custom("settings")])])
    func tabsByRole(role: SelectPlatformRole, expected: [HomeTab]) {
        let roots = makeRoots()
        
        #expect(roots.updateTabs(for: role).map(\.details.tag) == expected)
        #expect(SelectTabKind.kinds(for: role).map(\.tag) == expected)
    }
    
    @Test("The chats tab has the Select title and icon, the split view and the unread badge of the upstream one")
    func chatsTab() async throws {
        let split = NavigationSplitCoordinator(placeholderCoordinator: PlaceholderScreenCoordinator(hideBrandChrome: false))
        let upstream = TabDetails(tag: .chats, title: "Chats", icon: \.chat, selectedIcon: \.chatSolid)
        upstream.navigationSplitCoordinator = split
        upstream.badgeCount = 2
        
        let chats = try #require(makeRoots(chats: .init(coordinator: split, details: upstream)).updateTabs(for: .model).first?.details)
        
        #expect(chats.title == SL10n.screenSelectTabChats)
        #expect(chats.icon != upstream.icon)
        #expect(chats.selectedIcon != chats.icon)
        #expect(chats.navigationSplitCoordinator === split)
        #expect(chats.badgeCount == 2)
        
        for count in [5, 0] {
            let mirrored = deferFulfillment(chats.observe(\.badgeCount)) { $0 == count }
            upstream.badgeCount = count
            try await mirrored.fulfill()
        }
    }
    
    @Test("A new role rebuilds the tabs: the chats and the settings stay open, the selected tab stays selected")
    func roleChange() {
        let split = NavigationSplitCoordinator(placeholderCoordinator: PlaceholderScreenCoordinator(hideBrandChrome: false))
        let settings = NavigationStackCoordinator()
        settings.setRootCoordinator(PlaceholderScreenCoordinator(hideBrandChrome: false))
        let context = SelectSessionContext(userID: "@alice:select.test", apiClient: SelectAPIClientMock(.existingUser))
        let runtime = SelectRuntime()
        runtime.startSession(context)
        let tabCoordinator = NavigationTabCoordinator<HomeTab>()
        SelectHomeTabsHook(runtime: runtime).configure(tabCoordinator, defaults: [.init(coordinator: split, details: .init(tag: .chats, title: "Chats", icon: \.chat, selectedIcon: \.chatSolid))],
                                                       makeSettingsTab: { settings }, openRoute: { _ in })
        #expect(tabCoordinator.tabCoordinators.count == 3)
        tabCoordinator.selectedTab = .custom("settings")
        
        context.role.send(.superuser)
        
        #expect(tabCoordinator.tabCoordinators.count == 4)
        #expect(tabCoordinator.tabCoordinators.first === split)
        #expect(tabCoordinator.tabCoordinators.last === settings)
        #expect(settings.rootCoordinator != nil, "The settings weren't torn down")
        #expect(tabCoordinator.selectedTab == .custom("settings"))
        
        tabCoordinator.selectedTab = .custom("management")
        context.role.send(.model)
        
        #expect(tabCoordinator.tabCoordinators.count == 3)
        #expect(tabCoordinator.selectedTab == .chats, "The selected tab is gone")
        
        context.role.send(.superuser)
        
        #expect((tabCoordinator.tabCoordinators[2] as? NavigationStackCoordinator)?.rootCoordinator != nil, "«Управление» is made again")
    }
    
    @Test("«Создать группу» in the chats covers them with the new group")
    func createGroupFromChats() {
        let split = NavigationSplitCoordinator(placeholderCoordinator: PlaceholderScreenCoordinator(hideBrandChrome: false))
        let details = TabDetails(tag: .chats, title: "Chats", icon: \.chat, selectedIcon: \.chatSolid)
        details.navigationSplitCoordinator = split
        let runtime = SelectRuntime()
        runtime.startSession(SelectSessionContext(userID: "@alice:select.test", apiClient: SelectAPIClientMock(.existingUser)))
        SelectHomeTabsHook(runtime: runtime).configure(NavigationTabCoordinator(), defaults: [.init(coordinator: split, details: details)],
                                                       makeSettingsTab: { NavigationStackCoordinator() }, openRoute: { _ in })
        #expect(split.fullScreenCoverCoordinator == nil)
        
        runtime.createGroup?()
        
        #expect((split.fullScreenCoverCoordinator as? NavigationStackCoordinator)?.rootCoordinator is SelectHostingCoordinator)
    }
    
    @Test("«Мои запросы» is pushed on the settings")
    func myRequests() {
        let split = NavigationSplitCoordinator(placeholderCoordinator: PlaceholderScreenCoordinator(hideBrandChrome: false))
        let settings = NavigationStackCoordinator()
        let runtime = SelectRuntime()
        runtime.startSession(SelectSessionContext(userID: "@alice:select.test", apiClient: SelectAPIClientMock(.existingUser)))
        SelectHomeTabsHook(runtime: runtime).configure(NavigationTabCoordinator(), defaults: [.init(coordinator: split, details: .init(tag: .chats, title: "Chats", icon: \.chat, selectedIcon: \.chatSolid))],
                                                       makeSettingsTab: { settings }, openRoute: { _ in })
        
        runtime.openMyRequests?()
        
        #expect(settings.stackCoordinators.count == 1)
        #expect(settings.stackCoordinators.first is SelectHostingCoordinator)
    }
    
    @Test("The cached role is used first, then the backend's role replaces and caches it")
    func roleRefresh() async throws {
        let roleCache = SelectRoleCache(suiteName: "select.tabs.tests")
        roleCache.removeAll()
        roleCache.setRole(.manager, for: "@alice:select.test")
        let apiClient = SelectAPIClientMock(.existingUser)
        var profile = SelectContract.response(SelectProfile.self, of: .profile)
        profile = SelectProfile(userID: profile.userID, phone: profile.phone, nick: profile.nick, cityID: profile.cityID,
                                role: .admin, status: profile.status, canMessage: profile.canMessage)
        apiClient.profileUserIDReturnValue = .success(profile)
        let runtime = SelectRuntime()
        let hook = SelectRootFlowHook(runtime: runtime, apiClientFactory: .mock(apiClient), roleCache: roleCache)
        
        hook.configure(for: .userSession(UserSessionMock(.init(clientProxy: ClientProxyMock(.init(userID: "@alice:select.test"))))))
        let role = try #require(runtime.sessionContext?.role)
        #expect(role.value == .manager)
        
        try await deferFulfillment(role) { $0 == .admin }.fulfill()
        #expect(roleCache.role(for: "@alice:select.test") == .admin)
        roleCache.removeAll()
    }
    
    // MARK: - Helpers
    
    private func makeRoots(chats: SelectTabRoots.Tab? = nil) -> SelectTabRoots {
        SelectTabRoots(chats: chats ?? .init(coordinator: NavigationSplitCoordinator(placeholderCoordinator: PlaceholderScreenCoordinator(hideBrandChrome: false)),
                                             details: .init(tag: .chats, title: "Chats", icon: \.chat, selectedIcon: \.chatSolid)),
                       settings: NavigationStackCoordinator(),
                       context: SelectSessionContext(userID: "@alice:select.test", apiClient: SelectAPIClientMock(.existingUser)),
                       runtime: SelectRuntime())
    }
    
    @Test("A tab icon is drawn at 24 pt: the tab bar shows an image at its own size", arguments: [SelectIcon.chatsCircle, .houseLineFill, .gearSix])
    func tabIconSize(icon: SelectIcon) throws {
        let image = try #require(icon.uiImage(size: 24))
        #expect(image.size == CGSize(width: 24, height: 24))
        #expect(image.renderingMode == .alwaysTemplate)
    }
}
