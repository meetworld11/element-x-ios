//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Observation

/// Whether «Доступ к контактам» shows over the chats: once, to someone who has just registered.
///
/// Asking for the access and matching the address book are those of «Новый чат».
@Observable
final class SelectContactsAccessModel {
    private let userID: String
    private let contactsStore: SelectContactsStoreProtocol
    private let pendingContactsAccess: SelectPendingContactsAccess
    private let startChatModel: SelectStartChatModel
    private var isOffered = false
    
    init(userID: String,
         apiClient: SelectAPIClientProtocol,
         contactsStore: SelectContactsStoreProtocol,
         pendingContactsAccess: SelectPendingContactsAccess) {
        self.userID = userID
        self.contactsStore = contactsStore
        self.pendingContactsAccess = pendingContactsAccess
        startChatModel = SelectStartChatModel(apiClient: apiClient, contactsStore: contactsStore, defaultCountry: .current)
    }
    
    /// Ends with the answer to the system prompt: the matching goes on without the screen.
    var isPresented: Bool {
        isOffered && startChatModel.contactsState == .notRequested
    }
    
    /// Offers the access when the chats are open and the mandatory recovery key is set up.
    func offerIfNeeded(isHomeOpen: Bool, recoveryState: SecureBackupRecoveryState) {
        guard isHomeOpen, recoveryState == .enabled,
              contactsStore.access == .notDetermined,
              pendingContactsAccess.isPending(for: userID) else { return }
        isOffered = true
    }
    
    func allow() async {
        pendingContactsAccess.setPending(false, for: userID)
        await startChatModel.requestAccess()
    }
    
    func skip() {
        pendingContactsAccess.setPending(false, for: userID)
        isOffered = false
    }
}
