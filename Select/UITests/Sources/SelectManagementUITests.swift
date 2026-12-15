//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import XCTest

@MainActor
final class SelectManagementUITests: XCTestCase {
    func testSuperuserManagement() {
        let admin = SelectApplication.launch(.superuserManagement, environment: ["SELECT_UI_TESTS_ROLE": "admin"])
        XCTAssertTrue(admin.buttons[SelectA11yIdentifiers.tabMyGroups].waitForExistence(timeout: 30))
        XCTAssertFalse(admin.buttons[SelectA11yIdentifiers.tabManagement].exists, "Only a superuser has «Управление»")
        
        let superuser = SelectApplication.launch(.superuserManagement, environment: ["SELECT_UI_TESTS_ROLE": "superuser"])
        XCTAssertTrue(superuser.buttons[SelectA11yIdentifiers.tabManagement].waitForExistence(timeout: 30))
    }
    
    func testSuperuserModeration() async throws {
        let app = SelectApplication.launch(.superuserModeration, environment: ["SELECT_UI_TESTS_ROLE": "superuser"])
        let tab = app.buttons[SelectA11yIdentifiers.tabManagement]
        XCTAssertTrue(tab.waitForExistence(timeout: 30))
        tab.tap()
        XCTAssertTrue(app.staticTexts["Пользователи и роли"].waitForExistence(timeout: 10))
        try await app.assertScreenshot(step: 1)
        
        open("Пользователи и роли", in: app)
        XCTAssertTrue(app.staticTexts["@anna_k"].waitForExistence(timeout: 10))
        back(app)
        
        open("Жалобы", in: app)
        XCTAssertTrue(app.staticTexts["Пример текста сообщения"].waitForExistence(timeout: 10))
        back(app)
        
        open("Журнал действий", in: app)
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH %@", "user.block")).firstMatch.waitForExistence(timeout: 10))
        back(app)
        
        open("Настройки платформы", in: app)
        XCTAssertTrue(app.staticTexts["Москва"].waitForExistence(timeout: 10))
        app.buttons[SelectA11yIdentifiers.addCity].tap()
        app.typeText("Тбилиси")
        app.alerts.buttons["Добавить"].tap()
        XCTAssertTrue(app.staticTexts["Тбилиси"].waitForExistence(timeout: 10))
        try await app.assertScreenshot(step: 2)
    }
    
    // MARK: - Helpers
    
    private func open(_ section: String, in app: XCUIApplication) {
        app.staticTexts[section].firstMatch.tap()
    }
    
    private func back(_ app: XCUIApplication) {
        app.navigationBars.buttons.firstMatch.tap()
    }
}
