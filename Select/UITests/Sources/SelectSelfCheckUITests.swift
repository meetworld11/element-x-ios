//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import XCTest

/// AC-T1: `TEST_RUNNER_SELECT_TEST_SELFCHECK=1 Select/Tools/test.sh ui --scenario selfCheck` must fail because of this test.
final class SelectSelfCheckUITests: XCTestCase {
    func testSelfCheck() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["SELECT_TEST_SELFCHECK"] == "1", "Runs only for the test.sh self-check.")
        XCTFail("Self-check: test.sh has to report this failure.")
    }
}
