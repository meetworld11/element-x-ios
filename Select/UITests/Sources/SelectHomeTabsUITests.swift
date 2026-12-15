//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import XCTest

@MainActor
final class SelectHomeTabsUITests: XCTestCase {
    func testTabsByRole() async throws {
        let all = [SelectA11yIdentifiers.tabChats, SelectA11yIdentifiers.tabGroups, SelectA11yIdentifiers.tabMyGroups,
                   SelectA11yIdentifiers.tabManagement, SelectA11yIdentifiers.tabSettings]
        let expected = ["model": [SelectA11yIdentifiers.tabChats, SelectA11yIdentifiers.tabGroups, SelectA11yIdentifiers.tabSettings],
                        "manager": [SelectA11yIdentifiers.tabChats, SelectA11yIdentifiers.tabGroups, SelectA11yIdentifiers.tabSettings],
                        "admin": [SelectA11yIdentifiers.tabChats, SelectA11yIdentifiers.tabGroups, SelectA11yIdentifiers.tabMyGroups, SelectA11yIdentifiers.tabSettings],
                        "superuser": [SelectA11yIdentifiers.tabChats, SelectA11yIdentifiers.tabGroups, SelectA11yIdentifiers.tabManagement, SelectA11yIdentifiers.tabSettings]]
        
        for (step, role) in ["model", "manager", "admin", "superuser"].enumerated() {
            let app = SelectApplication.launch(.tabsByRole, environment: ["SELECT_UI_TESTS_ROLE": role])
            XCTAssertTrue(app.buttons[SelectA11yIdentifiers.tabChats].waitForExistence(timeout: 30), role)
            
            let shown = all.filter { app.buttons[$0].exists }
            XCTAssertEqual(shown, expected[role], role)
            try await app.assertScreenshot(step: step + 1)
            app.terminate()
        }
    }
}
