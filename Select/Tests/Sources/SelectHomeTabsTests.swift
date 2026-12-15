//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
@testable import ElementX
import Testing

struct SelectHomeTabsTests {
    typealias HomeTab = UserSessionFlowCoordinator.HomeTab
    
    @Test("Each role gets exactly its tabs in the tab bar order",
          arguments: [(SelectPlatformRole.model, [HomeTab.chats, .custom("groups"), .custom("settings")]),
                      (.manager, [.chats, .custom("groups"), .custom("settings")]),
                      (.admin, [.chats, .custom("groups"), .custom("myGroups"), .custom("settings")]),
                      (.superuser, [.chats, .custom("groups"), .custom("management"), .custom("settings")])])
    func tabsByRole(role: SelectPlatformRole, expected: [HomeTab]) {
        let roots = SelectTabRoots(chats: .init(coordinator: NavigationSplitCoordinator(placeholderCoordinator: PlaceholderScreenCoordinator(hideBrandChrome: false)),
                                                details: .init(tag: .chats, title: "Chats", icon: \.chat, selectedIcon: \.chatSolid)),
                                   settings: NavigationStackCoordinator(),
                                   context: SelectSessionContext(userID: "@alice:select.test", apiClient: SelectAPIClientMock(.existingUser)),
                                   runtime: SelectRuntime())
        
        #expect(roots.tabs(for: role).map(\.details.tag) == expected)
        #expect(SelectTabKind.kinds(for: role).map(\.tag) == expected)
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
}
