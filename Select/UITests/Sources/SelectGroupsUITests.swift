//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import XCTest

@MainActor
final class SelectGroupsUITests: XCTestCase {
    func testCitySelection() async throws {
        let app = SelectApplication.launch(.citySelection)
        openGroupsTab(app)
        XCTAssertTrue(app.staticTexts["Москва — книжный клуб"].waitForExistence(timeout: 10))
        
        app.buttons[SelectA11yIdentifiers.cityChip].tap()
        XCTAssertTrue(app.staticTexts["Мои города"].waitForExistence(timeout: 10))
        try await app.assertScreenshot(step: 1)
        
        // The sheet closes by a swipe down and by a tap above it.
        let title = app.staticTexts["Мои города"]
        app.staticTexts["Город"].firstMatch.swipeDown()
        XCTAssertTrue(title.waitForNonExistence(timeout: 5))
        app.buttons[SelectA11yIdentifiers.cityChip].tap()
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)).tap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 5))
        app.buttons[SelectA11yIdentifiers.cityChip].tap()
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        
        // «Изменить» takes a city out with its own button.
        app.buttons["Изменить"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Добавить город"].waitForExistence(timeout: 5))
        try await app.assertScreenshot(step: 3)
        app.buttons["Убрать из моих городов: Дубай"].firstMatch.tap()
        app.buttons["Добавить город"].tap()
        XCTAssertTrue(app.buttons["Добавить в мои города: Дубай"].firstMatch.waitForExistence(timeout: 5))
        app.staticTexts["Дубай"].firstMatch.tap()
        
        XCTAssertTrue(app.staticTexts["Дубай — выходные"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["Москва — книжный клуб"].exists)
        try await app.assertScreenshot(step: 2)
    }
    
    func testOpenGroupJoinLeave() async throws {
        let app = SelectApplication.launch(.openGroupJoinLeave)
        openGroupsTab(app)
        let join = app.buttons["Вступить"].firstMatch
        XCTAssertTrue(join.waitForExistence(timeout: 10))
        try await app.assertScreenshot(step: 1)
        join.tap()
        
        // In the group's chat, then its info.
        XCTAssertTrue(app.message("Сбор в 19:00 у входа").waitForExistence(timeout: 20))
        app.buttons[SelectA11yIdentifiers.roomHeader].tap()
        let leave = app.buttons["Покинуть группу"]
        XCTAssertTrue(leave.waitForExistence(timeout: 10))
        
        // The members without the bot; a tap opens the profile.
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Участники")).firstMatch.tap()
        let member = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Мария")).firstMatch
        XCTAssertTrue(member.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Модерация Select")).firstMatch.exists)
        member.tap()
        XCTAssertTrue(app.staticTexts[SelectA11yIdentifiers.profilePhone].waitForExistence(timeout: 10))
        app.goBack()
        
        XCTAssertTrue(leave.waitForExistence(timeout: 10))
        leave.tap()
        XCTAssertTrue(app.staticTexts["Покинуть группу?"].waitForExistence(timeout: 5))
        app.buttons["Покинуть"].tap()
        // Out of the group: neither its info nor its chat, the tabs are back.
        XCTAssertTrue(leave.waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.buttons[SelectA11yIdentifiers.roomHeader].waitForNonExistence(timeout: 5))
        let tab = app.buttons[SelectA11yIdentifiers.tabGroups]
        XCTAssertTrue(tab.waitForExistence(timeout: 5))
        XCTAssertTrue(tab.isHittable)
    }
    
    func testClosedGroupKnock() async throws {
        let app = SelectApplication.launch(.closedGroupKnock)
        openGroupsTab(app)
        let closedGroup = app.staticTexts["Ужины в центре"]
        XCTAssertTrue(closedGroup.waitForExistence(timeout: 10))
        closedGroup.tap()
        
        let request = app.buttons[SelectA11yIdentifiers.groupRequest]
        XCTAssertTrue(request.waitForExistence(timeout: 10))
        try await app.assertScreenshot(step: 1)
        request.tap()
        XCTAssertTrue(app.staticTexts["Запрос отправлен, ждём ответа админа"].waitForExistence(timeout: 10))
        
        // «Мои запросы» in the settings has it.
        app.goBack()
        app.buttons[SelectA11yIdentifiers.tabSettings].tap()
        app.buttons[SelectA11yIdentifiers.myRequests].tap()
        XCTAssertTrue(app.staticTexts["Ужины в центре"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Ждёт ответа"].exists)
        try await app.assertScreenshot(step: 2)
        app.goBack()
        
        // A rejected group says when asking again is possible.
        openGroupsTab(app)
        app.staticTexts["Москва — утренние прогулки"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Повторить можно после")).firstMatch.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Отправить запрос"].exists)
    }
    
    func testCreateGroup() async throws {
        let app = SelectApplication.launch(.createGroup, environment: ["SELECT_UI_TESTS_ROLE": "admin"])
        // The menu of the chats opens the same form.
        let menu = app.buttons["Создать"]
        XCTAssertTrue(menu.waitForExistence(timeout: 30))
        menu.tap()
        let createFromChats = app.buttons[SelectA11yIdentifiers.homeCreateGroup]
        XCTAssertTrue(createFromChats.waitForExistence(timeout: 30))
        createFromChats.tap()
        let name = app.textFields[SelectA11yIdentifiers.createGroupName]
        XCTAssertTrue(name.waitForExistence(timeout: 10))
        app.buttons["Отмена"].firstMatch.tap()
        XCTAssertTrue(name.waitForNonExistence(timeout: 10))
        
        openGroupsTab(app)
        let create = app.buttons[SelectA11yIdentifiers.createGroup]
        XCTAssertTrue(create.waitForExistence(timeout: 10))
        create.tap()
        
        XCTAssertTrue(name.waitForExistence(timeout: 10))
        name.tap()
        name.typeText("Ужины на Тверской\n")
        app.buttons[SelectA11yIdentifiers.createGroupCity].tap()
        app.buttons["Москва"].firstMatch.tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Закрытая")).firstMatch.tap()
        try await app.assertScreenshot(step: 1)
        app.buttons[SelectA11yIdentifiers.createGroupSubmit].tap()
        
        XCTAssertTrue(app.message("Сбор в 19:00 у входа").waitForExistence(timeout: 20), "The new group's chat opens")
    }
    
    func testAssignModerator() async throws {
        let app = SelectApplication.launch(.assignModerator, environment: ["SELECT_UI_TESTS_ROLE": "admin"])
        let tab = app.buttons[SelectA11yIdentifiers.tabMyGroups]
        XCTAssertTrue(tab.waitForExistence(timeout: 30))
        tab.tap()
        let group = app.staticTexts["Москва — общий чат"]
        XCTAssertTrue(group.waitForExistence(timeout: 10))
        group.tap()
        
        // Management: the bot isn't a member.
        XCTAssertTrue(app.staticTexts["Мария"].waitForExistence(timeout: 20))
        XCTAssertFalse(app.staticTexts["Модерация Select"].exists)
        try await app.assertScreenshot(step: 1)
        
        app.buttons["Модераторы"].tap()
        app.buttons[SelectA11yIdentifiers.assignModerator].tap()
        XCTAssertTrue(app.staticTexts["Назначить модератора"].firstMatch.waitForExistence(timeout: 10))
        app.buttons["Назначить: Мария"].firstMatch.tap()
        let actions = app.buttons["Действия: Мария"]
        XCTAssertTrue(actions.waitForExistence(timeout: 10), "Мария is a moderator")
        actions.tap()
        XCTAssertTrue(app.buttons["Снять модератора"].waitForExistence(timeout: 10))
        try await app.assertScreenshot(step: 2)
    }
    
    // MARK: - Helpers
    
    private func openGroupsTab(_ app: XCUIApplication) {
        let tab = app.buttons[SelectA11yIdentifiers.tabGroups]
        XCTAssertTrue(tab.waitForExistence(timeout: 30))
        tab.tap()
    }
}
