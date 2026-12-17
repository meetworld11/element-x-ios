//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// Who registered on this device and hasn't answered «Доступ к контактам» yet, kept between launches.
nonisolated struct SelectPendingContactsAccess: Sendable {
    /// The `UserDefaults` suite: a name rather than the defaults, which aren't `Sendable`.
    let suiteName: String
    
    static let live = SelectPendingContactsAccess(suiteName: "io.select.contacts-access")
    
    private var userDefaults: UserDefaults {
        UserDefaults(suiteName: suiteName) ?? .standard
    }
    
    func isPending(for userID: String) -> Bool {
        userDefaults.bool(forKey: userID)
    }
    
    func setPending(_ isPending: Bool, for userID: String) {
        if isPending {
            userDefaults.set(true, forKey: userID)
        } else {
            userDefaults.removeObject(forKey: userID)
        }
    }
    
    /// Forgets everyone, for the test roots.
    func removeAll() {
        UserDefaults.standard.removePersistentDomain(forName: suiteName)
    }
}
