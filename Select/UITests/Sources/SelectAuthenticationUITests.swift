//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import XCTest

@MainActor
final class SelectAuthenticationUITests: XCTestCase {
    func testLoginExisting() async throws {
        let app = SelectApplication.launch(.loginExisting)
        
        requestCode(app, number: "9161234567")
        enterCode(app, "000000")
        
        XCTAssertTrue(app.descendants(matching: .any)[SelectA11yIdentifiers.homeScreen].firstMatch.waitForExistence(timeout: 30))
        
        try await app.assertScreenshot()
    }
    
    func testOtpErrors() async throws {
        let app = SelectApplication.launch(.otpErrors)
        
        // A number without WhatsApp stays on the phone screen.
        requestCode(app, number: "9160000000")
        XCTAssertTrue(app.staticTexts[SelectA11yIdentifiers.loginError].waitForExistence(timeout: 10))
        try await app.assertScreenshot(step: 1)
        
        // Another number gets a code; a wrong code shows the error.
        let phoneField = app.textFields[SelectA11yIdentifiers.loginPhoneField]
        phoneField.tap()
        phoneField.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 13))
        typeSlowly(phoneField, "9161234567")
        app.buttons[SelectA11yIdentifiers.loginRequestCode].tap()
        enterCode(app, "111111")
        let error = app.staticTexts[SelectA11yIdentifiers.otpError]
        XCTAssertTrue(error.waitForExistence(timeout: 10))
        // The countdown ticks every second, so this screen is checked by elements, not a screenshot.
        XCTAssertTrue(app.staticTexts[SelectA11yIdentifiers.otpResendCountdown].exists, "A new code isn't available before resendAfter")
        XCTAssertFalse(app.buttons[SelectA11yIdentifiers.otpResend].exists)
        
        // Too many attempts.
        let codeField = app.textFields[SelectA11yIdentifiers.otpCodeField]
        codeField.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 6) + "999999")
        XCTAssertTrue(error.waitForExistence(timeout: 10))
        XCTAssertTrue(error.label.contains("15"), "The limit error shows the wait: \(error.label)")
    }
    
    func testLoginBlocked() async throws {
        let app = SelectApplication.launch(.loginBlocked)
        
        // The server ended the live session: a neutral «Сеанс завершён».
        let signInAgain = app.buttons[SelectA11yIdentifiers.signedOutSignIn]
        XCTAssertTrue(signInAgain.waitForExistence(timeout: 30))
        try await app.assertScreenshot(step: 1)
        signInAgain.tap()
        
        // The backend reports the block at the next sign-in.
        requestCode(app, number: "9161234567")
        enterCode(app, "333333")
        let signOut = app.buttons[SelectA11yIdentifiers.accountBlockedSignOut]
        XCTAssertTrue(signOut.waitForExistence(timeout: 10))
        try await app.assertScreenshot(step: 2)
        signOut.tap()
        
        // So does the Matrix login (M_USER_LOCKED).
        let phoneField = app.textFields[SelectA11yIdentifiers.loginPhoneField]
        XCTAssertTrue(phoneField.waitForExistence(timeout: 10))
        app.buttons[SelectA11yIdentifiers.loginRequestCode].tap()
        enterCode(app, "444444")
        XCTAssertTrue(signOut.waitForExistence(timeout: 10))
    }
    
    func testRegistrationUnder18() async throws {
        let app = SelectApplication.launch(.registrationUnder18)
        
        requestCode(app, number: "9161234567")
        enterCode(app, "000000")
        
        let continueButton = app.buttons[SelectA11yIdentifiers.roleContinue]
        XCTAssertTrue(continueButton.waitForExistence(timeout: 10))
        XCTAssertFalse(continueButton.isEnabled, "A role is required")
        app.buttons[SelectA11yIdentifiers.role("model")].tap()
        continueButton.tap()
        
        let birthDate = app.buttons[SelectA11yIdentifiers.profileBirthDate]
        XCTAssertTrue(birthDate.waitForExistence(timeout: 10))
        birthDate.tap()
        let yearWheel = app.pickerWheels.element(boundBy: 2)
        XCTAssertTrue(yearWheel.waitForExistence(timeout: 10))
        yearWheel.adjust(toPickerWheelValue: "2012")
        // The sheet has no preview, so its picture is here.
        try await app.assertScreenshot(step: 1)
        app.buttons[SelectA11yIdentifiers.profileBirthDateDone].tap()
        
        XCTAssertTrue(app.staticTexts[SelectA11yIdentifiers.profileUnderage].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons[SelectA11yIdentifiers.profileContinue].isEnabled)
        try await app.assertScreenshot()
    }
    
    func testRegistrationResume() async throws {
        let app = SelectApplication.launch(.registrationResume)
        
        let continueButton = app.buttons[SelectA11yIdentifiers.roleContinue]
        XCTAssertTrue(continueButton.waitForExistence(timeout: 30))
        XCTAssertTrue(continueButton.isEnabled, "The saved role is selected")
        try await app.assertScreenshot()
    }
    
    func testOnboardingAfterLogin() async throws {
        let app = SelectApplication.launch(.onboardingAfterLogin)
        
        requestCode(app, number: "9161234567")
        enterCode(app, "000000")
        
        // An existing account on a new device confirms it with the recovery key.
        let recoveryKey = app.buttons[SelectA11yIdentifiers.identityRecoveryKey]
        XCTAssertTrue(recoveryKey.waitForExistence(timeout: 30))
        XCTAssertTrue(app.buttons[SelectA11yIdentifiers.identityOtherDevice].exists)
        try await app.assertScreenshot(step: 1)
        recoveryKey.tap()
        
        let keyField = app.textFields[SelectA11yIdentifiers.recoveryKeyField]
        XCTAssertTrue(keyField.waitForExistence(timeout: 10))
        // On the first box, far from the field itself.
        keyField.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5)).withOffset(CGVector(dx: 0, dy: -120)).tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        keyField.typeText("EsTMnjecuHYAvtFhrzWF6ofoz3kC4XeHZ4bDsbe3swPALgxh")
        try await app.assertScreenshot(step: 2)
        app.buttons[SelectA11yIdentifiers.recoveryKeyConfirm].tap()
        
        // Then notifications, then the app.
        let notNow = app.buttons[SelectA11yIdentifiers.notificationsNotNow]
        XCTAssertTrue(notNow.waitForExistence(timeout: 10))
        try await app.assertScreenshot(step: 3)
        notNow.tap()
        XCTAssertTrue(app.descendants(matching: .any)[SelectA11yIdentifiers.homeScreen].firstMatch.waitForExistence(timeout: 10))
    }
    
    func testRegistrationModel() async throws {
        let app = SelectApplication.launch(.registrationModel)
        
        requestCode(app, number: "9161234567")
        enterCode(app, "000000")
        
        let continueButton = app.buttons[SelectA11yIdentifiers.roleContinue]
        XCTAssertTrue(continueButton.waitForExistence(timeout: 10))
        app.buttons[SelectA11yIdentifiers.role("model")].tap()
        continueButton.tap()
        
        // The profile.
        let name = app.textFields[SelectA11yIdentifiers.profileName]
        XCTAssertTrue(name.waitForExistence(timeout: 10))
        name.tap()
        name.typeText("Анна")
        let nick = app.textFields[SelectA11yIdentifiers.profileNick]
        nick.tap()
        typeSlowly(nick, "anna_k\n")
        app.buttons[SelectA11yIdentifiers.profileCity].tap()
        let city = app.buttons["Москва"]
        XCTAssertTrue(city.waitForExistence(timeout: 10))
        city.tap()
        app.buttons[SelectA11yIdentifiers.profileBirthDate].tap()
        let yearWheel = app.pickerWheels.element(boundBy: 2)
        XCTAssertTrue(yearWheel.waitForExistence(timeout: 10))
        yearWheel.adjust(toPickerWheelValue: "1999")
        app.buttons[SelectA11yIdentifiers.profileBirthDateDone].tap()
        // On the check mark: the terms label has a link.
        app.switches[SelectA11yIdentifiers.profileTerms].coordinate(withNormalizedOffset: CGVector(dx: 0.03, dy: 0.5)).tap()
        app.switches[SelectA11yIdentifiers.profilePersonalData].coordinate(withNormalizedOffset: CGVector(dx: 0.03, dy: 0.5)).tap()
        XCTAssertTrue(app.buttons[SelectA11yIdentifiers.profileContinue].isEnabled)
        app.buttons[SelectA11yIdentifiers.profileContinue].tap()
        
        // A new account can't go further than the recovery key gate.
        let setUp = app.buttons[SelectA11yIdentifiers.recoveryGateSetUp]
        XCTAssertTrue(setUp.waitForExistence(timeout: 30))
        XCTAssertFalse(app.tabBars.firstMatch.isHittable, "The tabs are hidden behind the gate")
        try await app.assertScreenshot(step: 1)
        setUp.tap()
        
        let copy = app.buttons[SelectA11yIdentifiers.recoveryKeyCopy]
        XCTAssertTrue(copy.waitForExistence(timeout: 10))
        copy.tap()
        app.buttons[SelectA11yIdentifiers.recoveryKeySaved].tap()
        let confirmSaved = app.alerts.buttons.element(boundBy: 1)
        XCTAssertTrue(confirmSaved.waitForExistence(timeout: 10))
        confirmSaved.tap()
        let done = app.buttons[SelectA11yIdentifiers.recoveryKeyDone]
        XCTAssertTrue(done.waitForExistence(timeout: 10))
        done.tap()
        
        // The key is set up: the gate opens, and the new user is asked for the contacts once.
        let skipContacts = app.buttons[SelectA11yIdentifiers.contactsAccessSkip]
        XCTAssertTrue(skipContacts.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons[SelectA11yIdentifiers.contactsAccessAllow].exists)
        skipContacts.tap()
        XCTAssertTrue(skipContacts.waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.descendants(matching: .any)[SelectA11yIdentifiers.homeScreen].firstMatch.waitForExistence(timeout: 10))
        XCTAssertFalse(setUp.exists)
        try await app.assertScreenshot(step: 2)
    }
    
    func testEncryptionResetByCode() async throws {
        let app = SelectApplication.launch(.encryptionResetByCode)
        
        requestCode(app, number: "9161234567")
        enterCode(app, "000000")
        
        // No other device and no key: reset.
        let reset = app.buttons[SelectA11yIdentifiers.identityReset]
        XCTAssertTrue(reset.waitForExistence(timeout: 30))
        reset.tap()
        let continueReset = app.buttons["encryption_reset-continue_reset"]
        XCTAssertTrue(continueReset.waitForExistence(timeout: 10))
        continueReset.tap()
        let alert = app.alerts.firstMatch
        if alert.waitForExistence(timeout: 2) {
            alert.buttons.allElementsBoundByIndex.first { !$0.label.contains("Отмена") }?.tap()
        }
        
        // A WhatsApp code instead of the password.
        let codeField = app.textFields[SelectA11yIdentifiers.reauthCodeField]
        XCTAssertTrue(codeField.waitForExistence(timeout: 10))
        try await app.assertScreenshot(step: 1, delay: .seconds(1))
        codeField.typeText("000000")
        
        // Then notifications, then the new mandatory key.
        let notNow = app.buttons[SelectA11yIdentifiers.notificationsNotNow]
        XCTAssertTrue(notNow.waitForExistence(timeout: 10))
        notNow.tap()
        XCTAssertTrue(app.buttons[SelectA11yIdentifiers.recoveryGateSetUp].waitForExistence(timeout: 10))
    }
    
    // MARK: - Helpers
    
    private func requestCode(_ app: XCUIApplication, number: String) {
        let phoneField = app.textFields[SelectA11yIdentifiers.loginPhoneField]
        XCTAssertTrue(phoneField.waitForExistence(timeout: 30))
        phoneField.tap()
        typeSlowly(phoneField, number)
        app.buttons[SelectA11yIdentifiers.loginRequestCode].tap()
    }
    
    /// One key at a time: the field reformats the number after each digit and fast typing loses keys.
    private func typeSlowly(_ element: XCUIElement, _ text: String) {
        for character in text {
            element.typeText(String(character))
        }
    }
    
    private func enterCode(_ app: XCUIApplication, _ code: String) {
        let codeField = app.textFields[SelectA11yIdentifiers.otpCodeField]
        XCTAssertTrue(codeField.waitForExistence(timeout: 10))
        codeField.typeText(code)
    }
}
