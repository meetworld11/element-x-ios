//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// Accessibility identifiers of Select views, shared by the views and the Select UI tests.
enum SelectA11yIdentifiers {
    static let homeScreen = "select-home-screen"
    static let homePinnedHeader = "select-home-pinned"
    static let homeCreateGroup = "select-home-create-group"
    static let contactsAccessAllow = "select-contacts-access-allow"
    static let contactsAccessSkip = "select-contacts-access-skip"
    static let newChatSearch = "select-new-chat-search"
    static let roomHeader = "select-room-header"
    static let roomCall = "select-room-call"
    static let composerAttach = "select-composer-attach"
    static let composerField = "select-composer-field"
    static let messageNotSent = "select-message-not-sent"
    static let composerSend = "select-composer-send"
    static let newChatAllowContacts = "select-new-chat-allow-contacts"
    static let newChatContacts = "select-new-chat-contacts"
    
    static func newChatWrite(_ userID: String) -> String {
        "select-new-chat-write-\(userID)"
    }
    
    static func chatRow(_ name: String) -> String {
        "select-chat-\(name)"
    }
    
    static let loginCountryButton = "select-login-country"
    static let loginPhoneField = "select-login-phone"
    static let loginError = "select-login-error"
    static let loginRequestCode = "select-login-request-code"
    static let otpCodeField = "select-otp-code"
    static let otpError = "select-otp-error"
    static let otpResendCountdown = "select-otp-resend-countdown"
    static let otpResend = "select-otp-resend"
    static let signedOutSignIn = "select-signed-out-sign-in"
    static let accountBlockedSignOut = "select-account-blocked-sign-out"
    static let roleContinue = "select-role-continue"
    static let profileContinue = "select-profile-continue"
    static let profileName = "select-profile-name"
    static let profileNick = "select-profile-nick"
    static let profileCity = "select-profile-city"
    static let profileBirthDate = "select-profile-birth-date"
    static let profileBirthDateDone = "select-profile-birth-date-done"
    static let profileUnderage = "select-profile-underage"
    static let profileTerms = "select-profile-terms"
    static let profilePersonalData = "select-profile-personal-data"
    static let identityOtherDevice = "select-identity-other-device"
    static let identityRecoveryKey = "select-identity-recovery-key"
    static let identityReset = "select-identity-reset"
    static let notificationsEnable = "select-notifications-enable"
    static let notificationsNotNow = "select-notifications-not-now"
    static let recoveryKeyGroups = "select-recovery-key-groups"
    static let recoveryKeyField = "select-recovery-key-field"
    static let recoveryKeyConfirm = "select-recovery-key-confirm"
    static let recoveryKeySaved = "select-recovery-key-saved"
    static let recoveryKeyDone = "select-recovery-key-done"
    static let recoveryKeyCopy = "select-recovery-key-copy"
    static let recoveryGateSetUp = "select-recovery-gate-set-up"
    static let recoveryGateConfirm = "select-recovery-gate-confirm"
    static let recoveryGateReset = "select-recovery-gate-reset"
    static let securityRecoveryKey = "select-security-recovery-key"
    static let reauthCodeField = "select-reauth-code"
    static let reauthError = "select-reauth-error"
    /// The upstream chats tab keeps its identifier.
    static let tabChats = "home_tabs-chats"
    static let tabGroups = "select-tab-groups"
    static let tabMyGroups = "select-tab-my-groups"
    static let tabManagement = "select-tab-management"
    static let tabSettings = "select-tab-settings"
    
    static let cityChip = "select-groups-city"
    static let myRequests = "select-groups-my-requests"
    static let createGroup = "select-groups-create"
    static let createGroupName = "select-create-group-name"
    static let createGroupCity = "select-create-group-city"
    static let createGroupSubmit = "select-create-group-submit"
    static let groupJoin = "select-group-join"
    static let groupRequest = "select-group-request"
    static let assignModerator = "select-group-assign-moderator"
    static let addCity = "select-management-add-city"
    static let cityName = "select-management-city-name"
    static let citySave = "select-management-city-save"
    static let reportSend = "select-report-send"
    static let roomJoinCall = "select-room-join-call"
    static let profilePhone = "select-profile-phone"
    static let profileBlockConfirm = "select-profile-block-confirm"
    static let settingsDMPolicy = "select-settings-dm-policy"
    static let settingsDeleteAccount = "select-settings-delete-account"
    static let settingsLogout = "select-settings-logout"
    
    /// A role card of «Кто вы?», by the role's raw value (`model`, `manager`, `admin`).
    static func role(_ role: String) -> String {
        "select-role-\(role)"
    }
}
