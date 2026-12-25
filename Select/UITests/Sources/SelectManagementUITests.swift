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
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "Анна Смирнова")).firstMatch.waitForExistence(timeout: 10))
        back(app)
        
        open("Жалобы", in: app)
        XCTAssertTrue(app.staticTexts["Пример текста сообщения"].waitForExistence(timeout: 10))
        try await app.assertScreenshot(step: 3)
        // Blocks only after a confirmation.
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Заблокировать:")).firstMatch.tap()
        let question = app.staticTexts["Заблокировать пользователя?"]
        XCTAssertTrue(question.waitForExistence(timeout: 10))
        let cancel = app.buttons["Отмена"]
        // Tapped during the sheet's animation, it misses.
        XCTAssertTrue(cancel.wait(for: \.isHittable, toEqual: true, timeout: 5))
        cancel.tap()
        XCTAssertTrue(question.waitForNonExistence(timeout: 5))
        back(app)
        
        open("Журнал действий", in: app)
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "Максим Громов · Пользователь заблокирован")).firstMatch.waitForExistence(timeout: 10))
        back(app)
        
        open("Настройки платформы", in: app)
        XCTAssertTrue(app.staticTexts["Москва"].waitForExistence(timeout: 10))
        app.buttons[SelectA11yIdentifiers.addCity].tap()
        let cityName = app.textFields[SelectA11yIdentifiers.cityName]
        XCTAssertTrue(cityName.waitForExistence(timeout: 10))
        cityName.tap()
        cityName.typeText("Казань")
        app.buttons[SelectA11yIdentifiers.citySave].tap()
        XCTAssertTrue(app.staticTexts["Казань"].waitForExistence(timeout: 10))
        try await app.assertScreenshot(step: 2)
    }
    
    // MARK: - Helpers
    
    /// The section's row, not the tile with the same title.
    private func open(_ section: String, in app: XCUIApplication) {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", section)).firstMatch.tap()
    }
    
    private func back(_ app: XCUIApplication) {
        app.goBack()
    }
}
