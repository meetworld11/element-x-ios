//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Testing

/// AC-T1: `TEST_RUNNER_SELECT_TEST_SELFCHECK=1 Select/Tools/test.sh fast` must fail because of this test.
struct SelectSelfCheckTests {
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SELECT_TEST_SELFCHECK"] == "1"))
    func selfCheckFails() {
        Issue.record("Self-check: test.sh has to report this failure.")
    }
}
