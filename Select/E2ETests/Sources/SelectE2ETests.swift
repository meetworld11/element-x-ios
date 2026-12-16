//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import XCTest

/// The key scenarios of the real app against the local stand (plan P3.3, AC-T6): nothing is mocked.
///
/// `test.sh e2e` seeds the stand and runs them. The app plays one person; the others act through `SelectStand`
/// (requests) and `SelectStandPeer` (encrypted messages).
@MainActor
final class SelectE2ETests: XCTestCase {
    private static let undecryptable = "Не удалось расшифровать сообщение"
    
    private var stand: SelectStand!
    
    override func setUp() async throws {
        continueAfterFailure = false
        stand = try SelectStand(seed: .load())
        try await stand.resetLimits()
    }
    
    /// A registered user signs in by the WhatsApp code and finds their groups.
    func testLogin() async throws {
        let app = XCUIApplication.launchSignedOut()
        try await app.signIn(phone: stand.seed.users.model.phone, to: stand)
        
        XCTAssertTrue(app.element(SelectA11yIdentifiers.chatRow(SelectStandSeed.openGroupName)).waitForExistence(timeout: 30))
        XCTAssertTrue(app.element(SelectA11yIdentifiers.chatRow(SelectStandSeed.closedGroupName)).exists)
    }
    
    /// A new number registers as a Model and gets to the app.
    func testRegistrationModel() async throws {
        let phone = SelectStand.randomPhone()
        let app = XCUIApplication.launchSignedOut()
        app.requestCode(phone: phone)
        app.enterCode(stand.seed.code)
        
        let continueButton = app.buttons[SelectA11yIdentifiers.roleContinue]
        XCTAssertTrue(continueButton.waitForExistence(timeout: 20))
        app.buttons[SelectA11yIdentifiers.role("model")].tap()
        continueButton.tap()
        
        let name = app.textFields[SelectA11yIdentifiers.profileName]
        XCTAssertTrue(name.waitForExistence(timeout: 10))
        name.tap()
        name.typeText("Анна")
        let nick = app.textFields[SelectA11yIdentifiers.profileNick]
        nick.tap()
        nick.typeSlowly(SelectStand.randomNick() + "\n")
        app.buttons[SelectA11yIdentifiers.profileCity].tap()
        app.buttons["Москва"].tapWhenSettled()
        app.buttons[SelectA11yIdentifiers.profileBirthDate].tap()
        let yearWheel = app.pickerWheels.element(boundBy: 2)
        XCTAssertTrue(yearWheel.waitForExistence(timeout: 10))
        yearWheel.adjust(toPickerWheelValue: "1999")
        app.buttons[SelectA11yIdentifiers.profileBirthDateDone].tap()
        // On the check mark: the terms label has a link.
        for consent in [SelectA11yIdentifiers.profileTerms, SelectA11yIdentifiers.profilePersonalData] {
            app.switches[consent].coordinate(withNormalizedOffset: CGVector(dx: 0.03, dy: 0.5)).tap()
        }
        app.buttons[SelectA11yIdentifiers.profileContinue].tap()
        
        try await app.completeOnboarding(on: stand)
        XCTAssertTrue(app.staticTexts["Чатов пока нет"].waitForExistence(timeout: 20))
        // The number is registered now: its code gives a JWT instead of a registration.
        _ = try await stand.jwt(phone: phone)
    }
    
    /// «Написать лично» under the Manager's message opens the direct chat; a message sent there can't be deleted.
    func testDirectMessage() async throws {
        let manager = stand.seed.users.manager
        let group = stand.seed.groups.open
        // The app offers «Написать лично» for admins and moderators of the group.
        try await stand.makeModerator(manager.userID, in: group.roomID, as: stand.signIn(stand.seed.users.admin))
        // The bot that writes for the Manager has no identity; signing in once gives the account one.
        try await SelectStandPeer(jwt: stand.jwt(phone: manager.phone)).signOut()
        // The device of an earlier run is unsigned once this run resets the keys, and the SDK then refuses to send.
        try await stand.signOutEverywhere(stand.signIn(stand.seed.users.user))
        // On a second run the direct chat has messages already.
        let user = try await stand.signIn(stand.seed.users.user)
        var earlierEventIDs: [String] = []
        for roomID in try await stand.directRoomIDs(with: manager.userID, as: user) {
            earlierEventIDs += try await stand.encryptedEventIDs(from: user.userID, in: roomID, as: user)
        }
        
        let app = XCUIApplication.launchSignedOut()
        try await app.signIn(phone: stand.seed.users.user.phone, to: stand)
        app.openChat(SelectStandSeed.openGroupName)
        XCTAssertTrue(app.staticTexts[SelectStandSeed.managerMessage].firstMatch.waitForExistence(timeout: 60), "The Manager's message is decrypted")
        app.buttons["Написать лично"].firstMatch.tapWhenSettled()
        XCTAssertTrue(app.staticTexts[SelectStandSeed.managerMessage].waitForNonExistence(timeout: 30), "The direct chat is open")
        
        let text = "Добрый день \(UUID().uuidString.prefix(8))"
        app.send(text)
        XCTAssertTrue(app.staticTexts[text].waitForExistence(timeout: 20))
        
        let (roomID, eventID) = try await eventually("the message reached the server") {
            for roomID in try await stand.directRoomIDs(with: manager.userID, as: user) {
                if let eventID = try await stand.encryptedEventIDs(from: user.userID, in: roomID, as: user).first, !earlierEventIDs.contains(eventID) {
                    return (roomID, eventID)
                }
            }
            return nil
        }
        let refusal = try await stand.redact(eventID, in: roomID, as: user)
        XCTAssertEqual(refusal.status, 403)
        XCTAssertEqual(refusal.errorCode, "M_FORBIDDEN")
        XCTAssertTrue(app.staticTexts[text].exists)
    }
    
    /// The first message of a stranger is an open chat at once: the server accepts the invite for the user.
    func testStrangerFirstMessage() async throws {
        let recipient = try await stand.register(name: "Получатель")
        let stranger = try await stand.register(name: "Незнакомка \(UUID().uuidString.prefix(4))")
        let peer = try await SelectStandPeer(jwt: stranger.jwt)
        
        let app = XCUIApplication.launchSignedOut()
        try await app.signIn(phone: recipient.phone, to: stand)
        
        let text = "Привет, мы не знакомы"
        let roomID = try await peer.startDirectChat(with: recipient.userID)
        try await peer.send(text, to: roomID)
        
        app.openChat(stranger.name)
        XCTAssertTrue(app.staticTexts[text].waitForExistence(timeout: 30), "The message is decrypted")
        XCTAssertFalse(app.buttons["Принять"].exists)
        XCTAssertFalse(app.buttons["Отклонить"].exists)
        try await peer.signOut()
    }
    
    /// A request to a closed group waits for its admin; once approved, the chat opens by itself.
    func testClosedGroupRequest() async throws {
        let applicant = try await stand.register(name: "Заявитель")
        let group = stand.seed.groups.closed
        
        let app = XCUIApplication.launchSignedOut()
        try await app.signIn(phone: applicant.phone, to: stand)
        app.openGroupPreview(SelectStandSeed.closedGroupName)
        app.buttons[SelectA11yIdentifiers.groupRequest].tapWhenSettled()
        XCTAssertTrue(app.staticTexts["Запрос отправлен, ждём ответа админа"].waitForExistence(timeout: 20))
        
        let admin = try await stand.signIn(stand.seed.users.admin)
        let membership = try await stand.membership(of: applicant.userID, in: group.roomID, as: admin)
        XCTAssertEqual(membership, "knock", "The admin has the request")
        XCTAssertFalse(app.element(SelectA11yIdentifiers.composerField).exists)
        try await stand.approve(applicant.userID, in: group.roomID, as: admin)
        
        XCTAssertTrue(app.element(SelectA11yIdentifiers.composerField).waitForExistence(timeout: 30), "The chat opens without another tap")
    }
    
    /// A new member of an open group sees nothing from before joining, not even a placeholder, and reads what comes after.
    func testOpenGroupHistory() async throws {
        let newcomer = try await stand.register(name: "Новенькая")
        let group = stand.seed.groups.open
        let member = try await stand.signIn(stand.seed.users.model)
        let earlierEventIDs = try await stand.encryptedEventIDs(from: member.userID, in: group.roomID, as: member)
        let peer = try await SelectStandPeer(jwt: stand.jwt(phone: stand.seed.users.model.phone))
        let before = "До вступления \(UUID().uuidString.prefix(8))"
        try await peer.send(before, to: group.roomID)
        try await eventually("the message before joining reached the server") {
            let eventIDs = try await stand.encryptedEventIDs(from: member.userID, in: group.roomID, as: member)
            return eventIDs.first == earlierEventIDs.first ? nil : ()
        }
        
        let app = XCUIApplication.launchSignedOut()
        try await app.signIn(phone: newcomer.phone, to: stand)
        app.openGroupPreview(SelectStandSeed.openGroupName)
        app.buttons[SelectA11yIdentifiers.groupJoin].tapWhenSettled()
        XCTAssertTrue(app.element(SelectA11yIdentifiers.composerField).waitForExistence(timeout: 30))
        
        try await peer.waitForMember(newcomer.userID, in: group.roomID)
        let after = "После вступления \(UUID().uuidString.prefix(8))"
        try await peer.send(after, to: group.roomID)
        
        XCTAssertTrue(app.staticTexts[after].waitForExistence(timeout: 30), "A new message is decrypted")
        let visibleEventIDs = try await stand.encryptedEventIDs(from: member.userID, in: group.roomID, as: stand.signIn(phone: newcomer.phone))
        XCTAssertEqual(visibleEventIDs.count, 1, "The server gives the newcomer only the message after joining")
        // Older events would come with the back-pagination, after the new message.
        try await Task.sleep(for: .seconds(5))
        XCTAssertFalse(app.staticTexts[before].exists)
        XCTAssertFalse(app.staticTexts[Self.undecryptable].exists)
        try await peer.signOut()
    }
    
    /// A complaint about a message reaches the platform's moderators with the decrypted text.
    func testComplaint() async throws {
        let reporter = try await stand.register(name: "Автор жалобы")
        let spammer = try await stand.register(name: "Спамер \(UUID().uuidString.prefix(4))")
        let peer = try await SelectStandPeer(jwt: spammer.jwt)
        
        let app = XCUIApplication.launchSignedOut()
        try await app.signIn(phone: reporter.phone, to: stand)
        let text = "Реклама, которую никто не ждал"
        try await peer.send(text, to: peer.startDirectChat(with: reporter.userID))
        app.openChat(spammer.name)
        let message = app.staticTexts[text]
        XCTAssertTrue(message.waitForExistence(timeout: 30))
        
        message.press(forDuration: 1.2)
        app.buttons["Пожаловаться"].tapWhenSettled()
        app.buttons["Спам"].tapWhenSettled()
        let send = app.buttons[SelectA11yIdentifiers.reportSend]
        send.tapWhenSettled()
        XCTAssertTrue(send.waitForNonExistence(timeout: 20), "The form closes once the complaint is sent")
        
        let superuser = try await stand.signIn(stand.seed.users.superuser)
        let complaint = try await eventually("the complaint is in the queue") {
            try await stand.complaint(about: spammer.userID, as: superuser)
        }
        XCTAssertEqual(complaint["authorId"] as? String, reporter.userID)
        XCTAssertEqual(complaint["reason"] as? String, "spam")
        let messages = complaint["messages"] as? [SelectStand.JSON] ?? []
        XCTAssertEqual(messages.map { $0["body"] as? String }, [text])
        try await peer.signOut()
    }
}
