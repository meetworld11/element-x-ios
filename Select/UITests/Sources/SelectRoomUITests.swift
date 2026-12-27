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
        XCTAssertTrue(app.buttons[SelectA11yIdentifiers.composerAttach].waitForNonExistence(timeout: 10))
        XCTAssertTrue(setUp.waitForExistence(timeout: 10))
        XCTAssertTrue(app.descendants(matching: .any)[SelectA11yIdentifiers.homeScreen].firstMatch.waitForNonExistence(timeout: 10), "The chats under the gate are hidden from accessibility")
    }
    
    func testDmMessageMenu() async throws {
        let app = SelectApplication.launch(.dmMessageMenu)
        
        // Own message: exactly reply, copy, forward, edit.
        let own = app.message("Да, буду в 19:30")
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
        let incoming = app.message("Привет! Ты в пятницу на ужине в центре?")
        XCTAssertTrue(incoming.waitForExistence(timeout: 10))
        incoming.press(forDuration: 1.2)
        XCTAssertTrue(app.buttons["Пожаловаться"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Изменить"].exists)
        XCTAssertFalse(app.buttons["Удалить"].exists)
    }
    
    func testWritePrivately() async throws {
        let app = SelectApplication.launch(.writePrivately)
        
        // The last message is of Ольга, the admin.
        XCTAssertTrue(app.staticTexts["Админ"].waitForExistence(timeout: 30))
        let messages = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Ольга'")).allElementsBoundByIndex
        let message = try XCTUnwrap(messages.filter { $0.label.contains(",") }.max { $0.frame.minY < $1.frame.minY })
        try await app.assertScreenshot(step: 1)
        
        message.press(forDuration: 1.2)
        let button = app.buttons["Написать лично"]
        XCTAssertTrue(button.waitForExistence(timeout: 10))
        button.tap()
        XCTAssertTrue(app.message("Да, буду в 19:30").waitForExistence(timeout: 10), "The direct chat with Ольга is open")
        app.message("Да, буду в 19:30").press(forDuration: 1.2)
        XCTAssertTrue(app.buttons["Ответить"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Написать лично"].exists, "The direct chat has no «Написать лично»")
    }
    
    func testStrangerFirstMessage() {
        let app = SelectApplication.launch(.strangerFirstMessage)
        
        XCTAssertTrue(app.message("Да, буду в 19:30").waitForExistence(timeout: 30), "The direct chat opens by itself")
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
    
    func testMessagingBasics() async throws {
        let app = SelectApplication.launch(.messagingBasics)
        XCTAssertTrue(app.descendants(matching: .any)[SelectA11yIdentifiers.composerField].firstMatch.waitForExistence(timeout: 30))
        
        // Text.
        send("Привет всем", in: app)
        XCTAssertTrue(app.message("Привет всем").waitForExistence(timeout: 10))
        
        // The keyboard stays after sending and goes on a tap outside of the composer.
        XCTAssertTrue(app.keyboards.firstMatch.exists)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)).tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5))
        
        // Reply.
        app.message("Привет! Ты в пятницу на ужине в центре?").press(forDuration: 1.2)
        app.buttons["Ответить"].tap()
        send("Да, приду", in: app)
        XCTAssertTrue(app.message("Да, приду").waitForExistence(timeout: 10))
        
        // Edit.
        app.message("Да, приду").press(forDuration: 1.2)
        app.buttons["Изменить"].tap()
        // Editing focuses the composer with the text, the cursor at its end.
        send(" точно", in: app, tappingField: false)
        XCTAssertTrue(app.message("Да, приду точно").waitForExistence(timeout: 10))
        
        // React, then take the reaction back.
        app.message("Да, буду в 19:30").press(forDuration: 1.2)
        app.buttons["👍️"].tap()
        // The pill under the message, not the menu's reaction that closes with it.
        let pill = app.buttons["👍️, 1"]
        XCTAssertTrue(pill.waitForExistence(timeout: 10))
        try await app.assertScreenshot(step: 1)
        pill.tap()
        XCTAssertTrue(pill.waitForNonExistence(timeout: 10), "The reaction is gone")
        
        // Forward: upstream's screen opens with the chats to send to.
        app.message("Да, буду в 19:30").press(forDuration: 1.2)
        app.buttons["Переслать"].tap()
        let forward = app.navigationBars.buttons["Отправить"]
        XCTAssertTrue(forward.waitForExistence(timeout: 10))
        XCTAssertFalse(forward.isEnabled, "No chat is picked")
    }
    
    func testCallEntry() async throws {
        let app = SelectApplication.launch(.callEntry)
        let join = app.buttons[SelectA11yIdentifiers.roomJoinCall]
        XCTAssertTrue(join.waitForExistence(timeout: 30), "The call in progress shows above the timeline")
        XCTAssertTrue(app.staticTexts["Идёт звонок"].exists)
        XCTAssertTrue(app.buttons[SelectA11yIdentifiers.roomCall].exists)
        try await app.assertScreenshot(step: 1)
        
        // The mock call service has the user in the call it's asked for, which leaves nothing to join.
        join.tap()
        XCTAssertTrue(join.waitForNonExistence(timeout: 10), "The call of this chat is requested")
        XCTAssertTrue(app.staticTexts["Идёт звонок"].exists)
    }
    
    // MARK: - Helpers
    
    private func send(_ text: String, in app: XCUIApplication, tappingField: Bool = true) {
        if tappingField {
            app.descendants(matching: .any)[SelectA11yIdentifiers.composerField].firstMatch.tap()
        }
        app.typeText(text)
        app.buttons[SelectA11yIdentifiers.composerSend].tap()
    }
}

extension XCUIApplication {
    /// The message with the text in the timeline: VoiceOver reads it with the author, the time and the status.
    func message(_ text: String) -> XCUIElement {
        staticTexts.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }
}
