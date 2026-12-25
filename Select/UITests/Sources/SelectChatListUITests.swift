//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import XCTest

@MainActor
final class SelectChatListUITests: XCTestCase {
    func testSwipeActions() async throws {
        let app = SelectApplication.launch(.swipeActions)
        // The first chat: which further mock chats the lazy list exposes to accessibility varies between runs.
        let first = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'select-chat-'")).firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 30))
        let chat = app.descendants(matching: .any)[first.identifier].firstMatch
        
        // Pin: the chat goes to the top with a pin.
        chat.swipeLeft()
        app.buttons["Закрепить"].tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "identifier == %@ AND label CONTAINS %@", first.identifier, "Закреплён")).firstMatch.waitForExistence(timeout: 10))
        
        // Mute: the crossed bell.
        chat.swipeLeft()
        app.buttons["Без звука"].tap()
        XCTAssertTrue(chat.label.contains("Без звука"))
        try await app.assertScreenshot()
        
        // Hide: the chat leaves the list.
        chat.swipeLeft()
        app.buttons["Скрыть"].tap()
        XCTAssertTrue(chat.waitForNonExistence(timeout: 10))
    }
}
