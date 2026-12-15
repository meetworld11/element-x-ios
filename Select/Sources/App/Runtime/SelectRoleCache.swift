//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// The platform role of each signed-in user, kept between launches so the tabs are right from the first frame.
nonisolated struct SelectRoleCache: Sendable {
    /// The `UserDefaults` suite: a name rather than the defaults, which aren't `Sendable`.
    let suiteName: String
    
    static let live = SelectRoleCache(suiteName: "io.select.roles")
    
    private var userDefaults: UserDefaults {
        UserDefaults(suiteName: suiteName) ?? .standard
    }
    
    func role(for userID: String) -> SelectPlatformRole? {
        userDefaults.string(forKey: userID).flatMap(SelectPlatformRole.init(rawValue:))
    }
    
    func setRole(_ role: SelectPlatformRole, for userID: String) {
        userDefaults.set(role.rawValue, forKey: userID)
    }
    
    /// Forgets every cached role, for the test roots.
    func removeAll() {
        UserDefaults.standard.removePersistentDomain(forName: suiteName)
    }
}
