//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import XCTest

/// The steps the scenarios share: signing in, the onboarding of a new device, the groups catalogue.
@MainActor
extension XCUIApplication {
    /// Launches the real app, signed out: `RESET_APP_SETTINGS` makes it forget its sessions and settings.
    static func launchSignedOut() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment = ["RESET_APP_SETTINGS": "true"]
        app.launch()
        return app
    }
    
    func element(_ identifier: String) -> XCUIElement {
        descendants(matching: .any)[identifier].firstMatch
    }
    
    // MARK: - Signing in
    
    /// Signs in by the WhatsApp code and goes through the onboarding to the chats.
    func signIn(phone: String, to stand: SelectStand) async throws {
        requestCode(phone: phone)
        enterCode(stand.seed.code)
        try await completeOnboarding(on: stand)
    }
    
    func requestCode(phone: String) {
        let phoneField = textFields[SelectA11yIdentifiers.loginPhoneField]
        XCTAssertTrue(phoneField.waitForExistence(timeout: 30))
        
        // Russia is the simulator's region, the seeded numbers are British.
        let dialCode = phone.hasPrefix("+44") ? "+44" : "+7"
        if dialCode != "+7" {
            buttons[SelectA11yIdentifiers.loginCountryButton].tap()
            buttons.matching(NSPredicate(format: "label CONTAINS %@", dialCode)).firstMatch.tapWhenSettled()
        }
        
        phoneField.tapWhenSettled()
        phoneField.typeSlowly(String(phone.dropFirst(dialCode.count)))
        buttons[SelectA11yIdentifiers.loginRequestCode].tap()
    }
    
    func enterCode(_ code: String) {
        let codeField = textFields[SelectA11yIdentifiers.otpCodeField]
        XCTAssertTrue(codeField.waitForExistence(timeout: 20))
        codeField.typeText(code)
    }
    
    /// Gets a new device to the chats: the reset of the keys when the account already has some (a second run on the same
    /// stand), no notifications, then the mandatory recovery key. Someone who has just registered in the app (`isNewUser`)
    /// also skips the contacts.
    func completeOnboarding(on stand: SelectStand, isNewUser: Bool = false) async throws {
        let notNow = buttons[SelectA11yIdentifiers.notificationsNotNow]
        let confirmation = buttons.matching(NSPredicate(format: "identifier IN %@", [SelectA11yIdentifiers.identityRecoveryKey,
                                                                                     SelectA11yIdentifiers.identityOtherDevice])).firstMatch
        XCTAssertTrue(wait(timeout: 60) { notNow.exists || confirmation.exists }, "The onboarding starts after signing in")
        if confirmation.exists {
            // The reset asks for another code within the minute after the sign-in.
            try await stand.resetLimits()
            resetKeys(code: stand.seed.code)
        }
        notNow.tapWhenSettled(timeout: 60)
        
        createRecoveryKey()
        if isNewUser {
            buttons[SelectA11yIdentifiers.contactsAccessSkip].tapWhenSettled(timeout: 30)
        }
        XCTAssertTrue(element(SelectA11yIdentifiers.homeScreen).waitForHittable(timeout: 30))
    }
    
    private func resetKeys(code: String) {
        buttons[SelectA11yIdentifiers.identityReset].tapWhenSettled()
        buttons["encryption_reset-continue_reset"].tapWhenSettled()
        alerts.buttons["Да, сбросить сейчас"].firstMatch.tapWhenSettled()
        let codeField = textFields[SelectA11yIdentifiers.reauthCodeField]
        XCTAssertTrue(codeField.waitForExistence(timeout: 20))
        codeField.typeText(code)
    }
    
    private func createRecoveryKey() {
        buttons[SelectA11yIdentifiers.recoveryGateSetUp].tapWhenSettled(timeout: 60)
        buttons[SelectA11yIdentifiers.recoveryKeyCopy].tapWhenSettled(timeout: 60)
        buttons[SelectA11yIdentifiers.recoveryKeySaved].tapWhenSettled()
        alerts.buttons.element(boundBy: 1).tapWhenSettled()
        buttons[SelectA11yIdentifiers.recoveryKeyDone].tapWhenSettled(timeout: 30)
    }
    
    // MARK: - Chats and groups
    
    func openChat(_ name: String, timeout: TimeInterval = 30) {
        let row = element(SelectA11yIdentifiers.chatRow(name))
        XCTAssertTrue(row.waitForExistence(timeout: timeout), "«\(name)» is in the chats")
        row.tap()
        XCTAssertTrue(element(SelectA11yIdentifiers.composerField).waitForExistence(timeout: 30))
    }
    
    /// Opens a group the user isn't in from the catalogue.
    func openGroupPreview(_ name: String) {
        buttons[SelectA11yIdentifiers.tabGroups].tap()
        // The groups of the earlier runs push it off the screen.
        let search = textFields["Поиск групп"]
        search.tapWhenSettled()
        search.typeText(name)
        let card = staticTexts[name]
        XCTAssertTrue(card.waitForExistence(timeout: 20), "«\(name)» is in the catalogue")
        card.tap()
    }
    
    func send(_ text: String) {
        // The placeholder has the same identifier.
        textViews[SelectA11yIdentifiers.composerField].firstMatch.tapWhenSettled()
        typeText(text)
        buttons[SelectA11yIdentifiers.composerSend].tap()
    }
    
    /// The message with the text in the timeline: VoiceOver reads it with the author, the time and the status.
    func message(_ text: String) -> XCUIElement {
        staticTexts.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }
    
    // MARK: - Waiting
    
    func wait(timeout: TimeInterval, until condition: () -> Bool) -> Bool {
        let deadline = Date.now.addingTimeInterval(timeout)
        while Date.now < deadline {
            if condition() {
                return true
            }
            RunLoop.current.run(until: .now.addingTimeInterval(0.5))
        }
        return condition()
    }
}

@MainActor
extension XCUIElement {
    func waitForHittable(timeout: TimeInterval) -> Bool {
        wait(for: \.isHittable, toEqual: true, timeout: timeout)
    }
    
    /// Taps once the element has stopped moving: a tap on a sheet that's still sliding in misses.
    func tapWhenSettled(timeout: TimeInterval = 20, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(waitForHittable(timeout: timeout), "\(self) can be tapped", file: file, line: line)
        var previous = CGRect.null
        let deadline = Date.now.addingTimeInterval(5)
        while frame != previous, Date.now < deadline {
            previous = frame
            RunLoop.current.run(until: .now.addingTimeInterval(0.4))
        }
        tap()
    }
    
    /// One key at a time: the phone and nick fields reformat the text and lose keys typed fast.
    func typeSlowly(_ text: String) {
        for character in text {
            typeText(String(character))
        }
    }
}
