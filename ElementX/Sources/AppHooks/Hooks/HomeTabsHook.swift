//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// Lets a downstream build choose the tabs of a signed-in session.
nonisolated protocol HomeTabsHookProtocol: Sendable {
    /// Sets the session's tabs on `tabCoordinator`, once: setting them again tears down the tabs that stay.
    ///
    /// `makeSettingsTab` builds the upstream settings flow as the root of a tab instead of a sheet.
    @MainActor func configure(_ tabCoordinator: NavigationTabCoordinator<UserSessionFlowCoordinator.HomeTab>,
                              defaults: [NavigationTabCoordinator<UserSessionFlowCoordinator.HomeTab>.Tab],
                              makeSettingsTab: @escaping @MainActor () -> NavigationStackCoordinator?)
}

struct DefaultHomeTabsHook: HomeTabsHookProtocol {
    func configure(_ tabCoordinator: NavigationTabCoordinator<UserSessionFlowCoordinator.HomeTab>,
                   defaults: [NavigationTabCoordinator<UserSessionFlowCoordinator.HomeTab>.Tab],
                   makeSettingsTab: @escaping @MainActor () -> NavigationStackCoordinator?) {
        tabCoordinator.setTabs(defaults)
    }
}
