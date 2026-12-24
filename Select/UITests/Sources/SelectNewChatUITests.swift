//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import XCTest

@MainActor
final class SelectNewChatUITests: XCTestCase {
    func testNewChatContacts() async throws {
        // Access given: Елена is on Select, the rest can be invited.
        var app = SelectApplication.launch(.newChatContacts)
        openNewChat(app)
        let allow = app.buttons[SelectA11yIdentifiers.newChatAllowContacts]
        XCTAssertTrue(allow.waitForExistence(timeout: 10))
        try await app.assertScreenshot(step: 1)
        allow.tap()
        XCTAssertTrue(app.buttons[SelectA11yIdentifiers.newChatWrite("@elena:select.test")].waitForExistence(timeout: 10))
        try await app.assertScreenshot(step: 2)
        
        // «Написать» creates the chat and opens it.
        app.buttons[SelectA11yIdentifiers.newChatWrite("@elena:select.test")].tap()
        XCTAssertTrue(app.buttons[SelectA11yIdentifiers.roomHeader].waitForExistence(timeout: 10))
        app.terminate()
        
        // Access refused: the way to Settings.
        app = SelectApplication.launch(.newChatContacts, environment: ["SELECT_UI_TESTS_CONTACTS": "denied"])
        openNewChat(app)
        XCTAssertTrue(app.buttons["Открыть настройки"].waitForExistence(timeout: 10))
        XCTAssertFalse(allow.exists)
    }
    
    private func openNewChat(_ app: XCUIApplication) {
        let newChat = app.buttons["Новый чат"]
        XCTAssertTrue(newChat.waitForExistence(timeout: 30))
        newChat.tap()
    }
}
