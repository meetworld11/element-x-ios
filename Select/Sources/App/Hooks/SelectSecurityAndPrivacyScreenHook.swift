//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// Keeps the history of a Select group as the server set it: saving the upstream screen would turn `joined`
/// into `invited` (AC-C17). Select links to its own group settings, this is the safety net.
struct SelectSecurityAndPrivacyScreenHook: SecurityAndPrivacyScreenHookProtocol {
    func update(_ viewState: SecurityAndPrivacyScreenViewState) -> SecurityAndPrivacyScreenViewState {
        viewState
    }
    
    func update(_ permissions: SecurityAndPrivacyScreenPermissions) -> SecurityAndPrivacyScreenPermissions {
        var permissions = permissions
        permissions.canEditHistoryVisibility = false
        return permissions
    }
}
