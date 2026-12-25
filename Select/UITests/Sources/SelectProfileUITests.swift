//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import XCTest

@MainActor
final class SelectProfileUITests: XCTestCase {
    func testReportMessage() async throws {
        let app = SelectApplication.launch(.reportMessage)
        let message = app.message("Привет! Ты в пятницу на ужине в центре?")
        XCTAssertTrue(message.waitForExistence(timeout: 30))
        message.press(forDuration: 1.2)
        app.buttons["Пожаловаться"].tap()
        
        // With the name: the complaint is about the message of someone the chat knows.
        let title = app.staticTexts["Пожаловаться: Анна Смирнова"]
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        app.buttons["Спам"].tap()
        try await app.assertScreenshot(step: 1)
        app.buttons[SelectA11yIdentifiers.reportSend].tap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 10), "The complaint went out and the sheet closed")
    }
    
    func testProfileView() async throws {
        let app = SelectApplication.launch(.profileView)
        let avatar = app.buttons["Открыть профиль: Ольга Соколова"]
        XCTAssertTrue(avatar.waitForExistence(timeout: 30))
        avatar.tap()
        // Upstream opens the member sheet first.
        let viewProfile = app.buttons["manage_room_member_sheet-view_profile"]
        if viewProfile.waitForExistence(timeout: 5) {
            viewProfile.tap()
        }
        
        let phone = app.staticTexts[SelectA11yIdentifiers.profilePhone]
        XCTAssertTrue(phone.waitForExistence(timeout: 10))
        XCTAssertEqual(phone.label, "+7 916 555-01-27")
        XCTAssertTrue(app.staticTexts["Пользователь ограничил сообщения"].exists)
        XCTAssertFalse(app.buttons["Написать"].isEnabled)
        try await app.assertScreenshot(step: 1)
        
        app.buttons["Пожаловаться"].tap()
        XCTAssertTrue(app.staticTexts["К жалобе приложится профиль пользователя"].waitForExistence(timeout: 10))
        app.buttons["Отмена"].tap()
        
        app.buttons["Заблокировать"].tap()
        let confirm = app.buttons[SelectA11yIdentifiers.profileBlockConfirm]
        XCTAssertTrue(confirm.waitForExistence(timeout: 10))
        confirm.tap()
        XCTAssertTrue(app.buttons["Разблокировать"].waitForExistence(timeout: 10), "The person is blocked")
    }
    
    func testWhoCanDmMe() async throws {
        let app = SelectApplication.launch(.whoCanDmMe)
        openSettings(app)
        app.buttons[SelectA11yIdentifiers.settingsDMPolicy].tap()
        let contacts = app.buttons["Только контакты"]
        XCTAssertTrue(contacts.waitForExistence(timeout: 10))
        contacts.tap()
        XCTAssertTrue(contacts.waitForSelection(timeout: 10))
        try await app.assertScreenshot(step: 1)
    }
    
    func testDeleteAccount() {
        let app = SelectApplication.launch(.deleteAccount)
        openSettings(app)
        app.buttons[SelectA11yIdentifiers.settingsDeleteAccount].tap()
        let field = app.descendants(matching: .any)[SelectA11yIdentifiers.reauthCodeField]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        for digit in "123456" {
            app.typeText(String(digit))
        }
        // Signs out without the question of «Выйти»: there's no account any more.
        XCTAssertFalse(app.staticTexts["Выйти из аккаунта?"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.descendants(matching: .any)[SelectA11yIdentifiers.loginPhoneField].waitForExistence(timeout: 30), "Back to signing in")
    }
    
    func testLogout() {
        let app = SelectApplication.launch(.logout)
        openSettings(app)
        app.buttons[SelectA11yIdentifiers.settingsLogout].tap()
        // «Отмена» goes back to the settings, and the question can be asked again.
        let question = app.staticTexts["Выйти из аккаунта?"]
        XCTAssertTrue(question.waitForExistence(timeout: 10))
        app.buttons["Отмена"].firstMatch.tap()
        XCTAssertTrue(question.waitForNonExistence(timeout: 5))
        app.buttons[SelectA11yIdentifiers.settingsLogout].tap()
        confirmSignOut(app)
        XCTAssertTrue(app.descendants(matching: .any)[SelectA11yIdentifiers.loginPhoneField].waitForExistence(timeout: 30), "Back to signing in")
    }
    
    // MARK: - Helpers
    
    /// The sheet asks first; its button keeps the upstream identifier.
    private func confirmSignOut(_ app: XCUIApplication) {
        let signOut = app.buttons["secure_backup_logout_confirmation-logout"]
        XCTAssertTrue(signOut.waitForExistence(timeout: 10))
        // Tapped during the sheet's animation, it misses.
        XCTAssertTrue(signOut.wait(for: \.isHittable, toEqual: true, timeout: 5))
        signOut.tap()
    }
    
    private func openSettings(_ app: XCUIApplication) {
        let tab = app.buttons[SelectA11yIdentifiers.tabSettings]
        XCTAssertTrue(tab.waitForExistence(timeout: 30))
        tab.tap()
    }
}

private extension XCUIElement {
    func waitForSelection(timeout: TimeInterval) -> Bool {
        let predicate = NSPredicate(format: "isSelected == true")
        return XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: self)], timeout: timeout) == .completed
    }
}
