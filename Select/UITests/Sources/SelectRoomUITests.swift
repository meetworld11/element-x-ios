//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import XCTest

@MainActor
final class SelectRoomUITests: XCTestCase {
    func testComposerNoPollsLocation() async throws {
        let app = SelectApplication.launch(.composerNoPollsLocation)
        let firstChat = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'select-chat-'")).firstMatch
        XCTAssertTrue(firstChat.waitForExistence(timeout: 30))
        firstChat.tap()
        
        let attach = app.buttons[SelectA11yIdentifiers.composerAttach]
        XCTAssertTrue(attach.waitForExistence(timeout: 10))
        attach.tap()
        XCTAssertTrue(app.buttons["Фото и видео"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Камера"].exists)
        XCTAssertTrue(app.buttons["Файл"].exists)
        XCTAssertFalse(app.buttons["Опрос"].exists)
        XCTAssertFalse(app.buttons["Геолокация"].exists)
        XCTAssertFalse(app.buttons["Местоположение"].exists)
        try await app.assertScreenshot()
    }
    
    func testRecoveryGateDeepLink() async throws {
        let app = SelectApplication.launch(.recoveryGateDeepLink)
        
        // The room opened from the push is behind the gate too.
        let setUp = app.buttons[SelectA11yIdentifiers.recoveryGateSetUp]
        XCTAssertTrue(setUp.waitForExistence(timeout: 30))
        XCTAssertFalse(app.buttons[SelectA11yIdentifiers.composerAttach].isHittable, "The composer is under the gate")
        try await app.assertScreenshot(step: 1)
        
        // Its choice goes back to the home screen's gate.
        setUp.tap()
        XCTAssertTrue(app.descendants(matching: .any)[SelectA11yIdentifiers.homeScreen].firstMatch.waitForExistence(timeout: 10))
    }
    
    func testDmMessageMenu() async throws {
        let app = SelectApplication.launch(.dmMessageMenu)
        
        // Own message: exactly reply, copy, forward, edit.
        let own = app.staticTexts["Да, буду в 19:30"]
        XCTAssertTrue(own.waitForExistence(timeout: 30))
        own.press(forDuration: 1.2)
        XCTAssertTrue(app.buttons["Изменить"].waitForExistence(timeout: 10))
        for title in ["Ответить", "Копировать", "Переслать"] {
            XCTAssertTrue(app.buttons[title].exists, title)
        }
        for title in ["Удалить", "Закрепить", "Пожаловаться"] {
            XCTAssertFalse(app.buttons[title].exists, title)
        }
        try await app.assertScreenshot(step: 1)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)).tap()
        
        // Incoming message: reply, copy, forward, report.
        let incoming = app.staticTexts["Привет! Ты в пятницу на ужине в центре?"]
        XCTAssertTrue(incoming.waitForExistence(timeout: 10))
        incoming.press(forDuration: 1.2)
        XCTAssertTrue(app.buttons["Пожаловаться"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Изменить"].exists)
        XCTAssertFalse(app.buttons["Удалить"].exists)
    }
    
    func testWritePrivately() async throws {
        let app = SelectApplication.launch(.writePrivately)
        
        // Only the admin's message offers it.
        let button = app.buttons["Написать лично"]
        XCTAssertTrue(button.waitForExistence(timeout: 30))
        XCTAssertEqual(app.buttons.matching(identifier: "Написать лично").count, 1)
        XCTAssertTrue(app.staticTexts["Админ"].exists)
        try await app.assertScreenshot(step: 1)
        
        button.tap()
        XCTAssertTrue(app.staticTexts["Да, буду в 19:30"].waitForExistence(timeout: 10), "The direct chat with Ольга is open")
        XCTAssertFalse(app.buttons["Написать лично"].exists, "The direct chat has no «Написать лично»")
    }
    
    func testStrangerFirstMessage() {
        let app = SelectApplication.launch(.strangerFirstMessage)
        
        XCTAssertTrue(app.staticTexts["Да, буду в 19:30"].waitForExistence(timeout: 30), "The direct chat opens by itself")
        XCTAssertFalse(app.buttons["Принять"].exists)
        XCTAssertFalse(app.buttons["Отклонить"].exists)
    }
    
    func testDmNoLeave() async throws {
        let app = SelectApplication.launch(.dmNoLeave)
        
        let header = app.buttons[SelectA11yIdentifiers.roomHeader]
        XCTAssertTrue(header.waitForExistence(timeout: 30))
        header.tap()
        XCTAssertTrue(app.buttons["Заблокировать"].waitForExistence(timeout: 10))
        for title in ["Покинуть", "Покинуть беседу", "Изменить", "Редактировать"] {
            XCTAssertFalse(app.buttons[title].exists, title)
        }
        try await app.assertScreenshot(step: 1)
    }
}
