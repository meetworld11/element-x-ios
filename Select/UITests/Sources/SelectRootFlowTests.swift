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
        
        XCTAssertTrue(app.descendants(matching: .any)[SelectA11yIdentifiers.homeScreen].firstMatch.waitForExistence(timeout: 30))
        
        try await app.assertScreenshot()
    }
}
