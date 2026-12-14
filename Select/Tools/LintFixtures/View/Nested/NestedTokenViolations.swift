//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

// Files in folders nested under `View/` are checked too (see TokenViolations.swift). Never compiled.
struct NestedTokenViolations: View {
    var body: some View {
        Text("Вложенная папка")
            .padding(8) // violation: select_literal_spacing
    }
}
