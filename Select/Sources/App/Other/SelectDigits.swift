//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

extension String {
    /// The digits of the text as ASCII 0–9, whatever script they're written in: «٩١٦ a» → `916`.
    nonisolated var selectASCIIDigits: String {
        compactMap(\.wholeNumberValue)
            .filter { (0...9).contains($0) }
            .map { String($0) }
            .joined()
    }
}
