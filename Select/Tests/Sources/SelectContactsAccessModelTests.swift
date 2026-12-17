//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Testing

final class SelectContactsAccessModelTests {
    private static let userID = "@alice:select.test"
    
    private let pendingContactsAccess = SelectPendingContactsAccess(suiteName: "select.contacts-access.tests")
    private let apiClient = SelectAPIClientMock(.existingUser)
    private var model: SelectContactsAccessModel!
    
    init() {
        pendingContactsAccess.removeAll()
    }
    
    isolated deinit {
        pendingContactsAccess.removeAll()
    }
    
    @Test("Only a new user sees it, over the open chats, with the recovery key set up and the access not asked for yet",
          arguments: [(true, true, SecureBackupRecoveryState.enabled, SelectContactsAccess.notDetermined, true),
                      (false, true, .enabled, .notDetermined, false),
                      (true, false, .enabled, .notDetermined, false),
                      (true, true, .unknown, .notDetermined, false),
                      (true, true, .disabled, .notDetermined, false),
                      (true, true, .settingUp, .notDetermined, false),
                      (true, true, .incomplete, .notDetermined, false),
                      (true, true, .enabled, .authorized, false),
                      (true, true, .enabled, .denied, false)])
    func offer(isNewUser: Bool, isHomeOpen: Bool, recoveryState: SecureBackupRecoveryState, access: SelectContactsAccess, expected: Bool) {
        setupModel(isNewUser: isNewUser, contactsStore: SelectFixedContactsStore(access: access))
        #expect(!model.isPresented)
        
        model.offerIfNeeded(isHomeOpen: isHomeOpen, recoveryState: recoveryState)
        
        #expect(model.isPresented == expected)
    }
    
    @Test("It stays until it's answered, though the chats are covered by it")
    func coveredHome() {
        setupModel()
        model.offerIfNeeded(isHomeOpen: true, recoveryState: .enabled)
        
        model.offerIfNeeded(isHomeOpen: false, recoveryState: .enabled)
        
        #expect(model.isPresented)
    }
    
    @Test("Skipping closes it for good and asks for nothing")
    func skip() {
        let contactsStore = SelectFixedContactsStore(access: .notDetermined)
        setupModel(contactsStore: contactsStore)
        model.offerIfNeeded(isHomeOpen: true, recoveryState: .enabled)
        #expect(model.isPresented)
        
        model.skip()
        #expect(!model.isPresented)
        #expect(contactsStore.access == .notDetermined)
        
        model.offerIfNeeded(isHomeOpen: true, recoveryState: .enabled)
        #expect(!model.isPresented)
        #expect(!pendingContactsAccess.isPending(for: Self.userID))
    }
    
    @Test("Allowing closes it for good; the address book is matched only with the access",
          arguments: [true, false])
    func allow(isGranted: Bool) async {
        setupModel(contactsStore: isGranted ? SelectFixedContactsStore(access: .notDetermined) : RefusingContactsStore())
        model.offerIfNeeded(isHomeOpen: true, recoveryState: .enabled)
        #expect(model.isPresented)
        
        await model.allow()
        
        #expect(!model.isPresented)
        #expect(!pendingContactsAccess.isPending(for: Self.userID))
        #expect(apiClient.matchContactsPepperVersionHashesCalled == isGranted)
    }
    
    // MARK: - Helpers
    
    private func setupModel(isNewUser: Bool = true, contactsStore: SelectContactsStoreProtocol = SelectFixedContactsStore(access: .notDetermined)) {
        pendingContactsAccess.setPending(isNewUser, for: Self.userID)
        model = SelectContactsAccessModel(userID: Self.userID, apiClient: apiClient, contactsStore: contactsStore, pendingContactsAccess: pendingContactsAccess)
    }
}

/// An address book whose owner answers the system prompt with «Не разрешать».
private final class RefusingContactsStore: SelectContactsStoreProtocol {
    private(set) var access = SelectContactsAccess.notDetermined
    
    func requestAccess() async -> Bool {
        access = .denied
        return false
    }
    
    func contacts() async -> [SelectDeviceContact] {
        []
    }
}
