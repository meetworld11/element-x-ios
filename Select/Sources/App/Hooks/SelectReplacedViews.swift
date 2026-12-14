//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Upstream screens that Select replaces; a missing replacement asserts in debug builds.
enum SelectReplacedViews {
    static let expectedTypes: [any View.Type] = [
        HomeScreen.self
    ]
}
