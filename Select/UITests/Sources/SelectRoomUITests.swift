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
}
