//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import XCTest

@MainActor
final class SelectRootFlowTests: XCTestCase {
    func testRestoreSession() async throws {
        let app = SelectApplication.launch(.restoreSession)
        
        let badge = app.staticTexts[SelectA11yIdentifiers.homeSessionBadge]
        XCTAssertTrue(badge.waitForExistence(timeout: 30))
        XCTAssertTrue(badge.label.contains("@alice:select.test"))
        
        try await app.assertScreenshot()
    }
}
