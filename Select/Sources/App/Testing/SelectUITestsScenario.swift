//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// Select UI test scenarios, launched with `UI_TESTS_SCREEN=select:<rawValue>`.
///
/// Shared with the `SelectUITests` runner. The required list lives in `Select/Tests/test-matrix.yml`.
enum SelectUITestsScenario: String, CaseIterable {
    /// A stored session is restored at launch and the home screen shows the Select session.
    case restoreSession
    /// A known number signs in by the WhatsApp code and lands on the home screen.
    case loginExisting
    /// The code errors: a number without WhatsApp, a wrong code, too many attempts, the resend countdown.
    case otpErrors
    /// A live session ends («Сеанс завершён»); signing in again shows «Аккаунт заблокирован» from the backend
    /// (code `333333`) and from the Matrix login (code `444444`).
    case loginBlocked
    /// A new number registers; a birth date under 18 stops the registration.
    case registrationUnder18
    /// The app restarts with an unfinished registration and opens at «Кто вы?».
    case registrationResume
    /// An existing account on a new device: confirm the device with the recovery key, then notifications.
    case onboardingAfterLogin
    /// A new Model registers and can't reach the chats until the mandatory recovery key is created.
    case registrationModel
    /// A new device without the recovery key resets the keys with a WhatsApp code and sets up a new key.
    case encryptionResetByCode
    /// The tabs of the role in `SELECT_UI_TESTS_ROLE`.
    case tabsByRole
    /// Pin, mute and hide chats by swiping in the chat list.
    case swipeActions
    /// «⊕» → «Новый чат»: access to contacts given, or refused with `SELECT_UI_TESTS_CONTACTS=denied`.
    case newChatContacts
    /// A chat's attachment menu has no polls or locations.
    case composerNoPollsLocation
    /// A new account without a recovery key opens a room from a push: the gate covers the room too.
    case recoveryGateDeepLink
    /// Long press in a direct chat: the own and the incoming message menus.
    case dmMessageMenu
    /// Group messages by a member and by the admin with «Написать лично»; the admin's opens the direct chat with her.
    case writePrivately
    /// An invited direct chat from a stranger opened by its route: it opens without «Принять / Отклонить».
    case strangerFirstMessage
    /// The details of a direct chat: no leaving, renaming or new avatar.
    case dmNoLeave
    /// Send, reply, edit, react and unreact, forward: through the Select composer and timeline.
    case messagingBasics
    /// The catalogue's city picker: another city, a star for «Мои города».
    case citySelection
    /// «Вступить» on an open group's card leads into its chat; «Покинуть группу» from its info.
    case openGroupJoinLeave
    /// A request to a closed group, then «Мои запросы»; a rejected group shows when asking again is possible.
    case closedGroupKnock
    /// An admin creates a closed group and lands in its chat.
    case createGroup
    /// The admin opens a group from «Мои группы» and makes a member its moderator.
    case assignModerator
    /// Only a superuser has «Управление».
    case superuserManagement
    /// Every section of «Управление» shows the backend's data; a city is added.
    case superuserModeration
    /// A complaint about a message in a direct chat: reason, notice, sent.
    case reportMessage
    /// A group member's profile from the timeline: phone, no birth date, blocking, a complaint without text,
    /// «Пользователь ограничил сообщения».
    case profileView
    /// «Кто может писать мне» saves «Только контакты».
    case whoCanDmMe
    /// «Удалить аккаунт»: the WhatsApp code, `DELETE /me`, back to signing in.
    case deleteAccount
    /// «Выйти» leads back to signing in.
    case logout
    /// A group with a call in progress: the banner, joining, the call buttons.
    case callEntry
}
