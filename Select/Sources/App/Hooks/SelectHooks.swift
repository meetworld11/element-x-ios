//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// What the Select hooks need from the outside world: live values in the app, mocks in the test roots.
struct SelectDependencies {
    let runtime: SelectRuntime
    /// The Matrix server name (`SELECT_SERVER_NAME`).
    let serverName: String
    let apiClientFactory: SelectAPIClientFactory
    /// Where an unfinished registration waits between launches.
    var registrationStore: SelectRegistrationStoreProtocol = SelectInMemoryRegistrationStore()
    /// The registration photo waiting for a session.
    var pendingAvatar = SelectPendingAvatar(fileURL: .temporaryDirectory.appending(path: "select-pending-avatar"))
    /// Who still has to see «Доступ к контактам».
    var pendingContactsAccess = SelectPendingContactsAccess(suiteName: "io.select.tests.contacts-access")
    /// The phone's address book.
    var contactsStore: SelectContactsStoreProtocol = SelectFixedContactsStore(access: .notDetermined)
    /// The platform roles between launches.
    var roleCache = SelectRoleCache(suiteName: "io.select.tests.roles")
    
    static func live() -> SelectDependencies {
        let serverName = InfoPlistReader.main.selectServerName
        return SelectDependencies(runtime: SelectRuntime(),
                                  serverName: serverName,
                                  apiClientFactory: .live(serverName: serverName),
                                  registrationStore: SelectKeychainRegistrationStore(accessGroup: InfoPlistReader.main.keychainAccessGroupIdentifier),
                                  pendingAvatar: .live,
                                  pendingContactsAccess: .live,
                                  contactsStore: SelectContactsStore(),
                                  roleCache: .live)
    }
}

/// The single place that registers every Select hook on an `AppHooks` instance.
///
/// `AppHooks.setUp()` calls it with live dependencies and the Select test roots with mocks.
/// Calling it again overwrites the previous registrations.
enum SelectHooks {
    private static let keyboardDismisser = SelectKeyboardDismisser()
    
    static func register(on appHooks: AppHooks, dependencies: SelectDependencies) {
        appHooks.registerAppSettingsHook(SelectAppSettingsHook(serverName: dependencies.serverName))
        appHooks.registerRootFlowHook(SelectRootFlowHook(runtime: dependencies.runtime,
                                                         apiClientFactory: dependencies.apiClientFactory,
                                                         pendingAvatar: dependencies.pendingAvatar,
                                                         roleCache: dependencies.roleCache,
                                                         contactsStore: dependencies.contactsStore))
        appHooks.registerUserSessionHook(SelectUserSessionHook(runtime: dependencies.runtime))
        appHooks.registerAuthenticationFlowHook(SelectAuthenticationFlowHook(serverName: dependencies.serverName,
                                                                             apiClientFactory: dependencies.apiClientFactory,
                                                                             registrationStore: dependencies.registrationStore,
                                                                             pendingAvatar: dependencies.pendingAvatar,
                                                                             pendingContactsAccess: dependencies.pendingContactsAccess,
                                                                             roleCache: dependencies.roleCache))
        TimelineItemViewHooks.register(SelectTimelineItemViewHook(runtime: dependencies.runtime))
        ScreenViewHooks.register(SelectScreenViewHook(runtime: dependencies.runtime,
                                                      links: SelectLinks(serverName: dependencies.serverName),
                                                      contactsStore: dependencies.contactsStore,
                                                      pendingContactsAccess: dependencies.pendingContactsAccess),
                                 expecting: SelectReplacedViews.expectedTypes)
        keyboardDismisser.start()
    }
}
