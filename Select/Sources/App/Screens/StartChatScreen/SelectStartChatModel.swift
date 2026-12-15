//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Observation

/// A person «Новый чат» can write to.
struct SelectStartChatPerson: Identifiable, Equatable {
    let userID: String
    let name: String
    /// `@nick`, or `nil` for a contact.
    let nick: String?
    /// `false` when the person's «Кто может писать мне» doesn't allow the current user (AC-C23).
    let canMessage: Bool
    
    var id: String {
        userID
    }
}

/// «Новый чат» (Figma 1:2916; access 1:2495, 1:2775, 1:2802; syncing 1:2854): contacts already on Select,
/// contacts to invite and the exact nick search, all through the Select backend.
///
/// Opening the chat stays upstream: the screen sends `.selectUser` to the upstream start chat view model.
@Observable
final class SelectStartChatModel {
    enum ContactsState: Equatable {
        case notRequested
        case denied
        case syncing
        case loaded
    }
    
    private let apiClient: SelectAPIClientProtocol
    private let contactsStore: SelectContactsStoreProtocol
    private let contactsService: SelectContactsService
    @ObservationIgnored private var searchTask: Task<Void, Never>?
    
    private(set) var contactsState: ContactsState
    private(set) var onSelect: [SelectStartChatPerson] = []
    private(set) var notOnSelect: [SelectDeviceContact] = []
    private(set) var searchResults: [SelectStartChatPerson] = []
    private(set) var isSearching = false
    var query = "" {
        didSet { search() }
    }
    
    init(apiClient: SelectAPIClientProtocol, contactsStore: SelectContactsStoreProtocol, defaultCountry: SelectCountry) {
        self.apiClient = apiClient
        self.contactsStore = contactsStore
        contactsService = SelectContactsService(apiClient: apiClient, defaultCountry: defaultCountry)
        contactsState = switch contactsStore.access {
        case .notDetermined: .notRequested
        case .denied: .denied
        case .authorized: .syncing
        }
    }
    
    /// Matches the address book when access is already given.
    func load() async {
        guard contactsStore.access == .authorized else { return }
        await syncContacts()
    }
    
    func requestAccess() async {
        guard await contactsStore.requestAccess() else {
            contactsState = .denied
            return
        }
        await syncContacts()
    }
    
    // MARK: - Private
    
    private func syncContacts() async {
        contactsState = .syncing
        let contacts = await contactsStore.contacts()
        switch await contactsService.match(contacts) {
        case .success(let match):
            onSelect = match.onSelect.map { SelectStartChatPerson(userID: $0.userID, name: $0.contact.name, nick: nil, canMessage: true) }
            notOnSelect = match.notOnSelect
        case .failure(let error):
            MXLog.error("Matching the contacts failed: \(error)")
            notOnSelect = contacts
        }
        contactsState = .loaded
    }
    
    private func search() {
        searchTask?.cancel()
        let query = query.trimmingCharacters(in: .whitespaces).trimmingCharacters(in: CharacterSet(charactersIn: "@"))
        guard query.count >= 2 else {
            searchResults = []
            isSearching = false
            return
        }
        isSearching = true
        searchTask = Task { [weak self] in
            guard let self else { return }
            let result = await apiClient.searchPeople(query: query, limit: 20)
            guard !Task.isCancelled else { return }
            if case let .success(people) = result {
                searchResults = people.map { SelectStartChatPerson(userID: $0.userID, name: "@\($0.nick)", nick: $0.nick, canMessage: $0.canMessage) }
            } else {
                searchResults = []
            }
            isSearching = false
        }
    }
}
