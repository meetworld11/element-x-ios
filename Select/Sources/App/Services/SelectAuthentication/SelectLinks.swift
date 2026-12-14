//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// The public pages of the Select server: terms of service and support.
nonisolated struct SelectLinks: Sendable {
    let terms: URL
    let support: URL
    
    init(serverName: String) {
        let base = URL(string: "https://\(serverName)") ?? "https://select.test"
        terms = base.appending(path: "terms")
        support = base.appending(path: "support")
    }
}
