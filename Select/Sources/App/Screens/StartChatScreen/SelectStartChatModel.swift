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
    /// The contact's name, or the nick of someone found: ``SelectStartChatModel/name(of:)`` has the one from the profile.
    let name: String
    /// `nil` for a contact: the match gives only the user ID.
    let nick: String?
    /// `false` when the person's «Кто может писать мне» doesn't allow the current user (AC-C23).
    let canMessage: Bool
    
    var id: String {
        userID
    }
}

/// «Новый чат» (Figma 1:2916; access 1:2775, 1:2802; syncing 1:2854): contacts already on Select,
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
    private let userProfiles: SelectUserProfiles
    @ObservationIgnored private var searchTask: Task<Void, Never>?
    
    private(set) var contactsState: ContactsState
    private(set) var contactsOnSelect: [SelectStartChatPerson] = []
    private(set) var contactsNotOnSelect: [SelectDeviceContact] = []
    private(set) var searchResults: [SelectStartChatPerson] = []
    private(set) var isSearching = false
    /// The nicks of the contacts on Select, by user ID.
    private(set) var contactNicks: [String: String] = [:]
    @ObservationIgnored private var requestedDetails: Set<String> = []
    var query = "" {
        didSet { search() }
    }
    
    init(apiClient: SelectAPIClientProtocol,
         contactsStore: SelectContactsStoreProtocol,
         defaultCountry: SelectCountry,
         userProfiles: SelectUserProfiles = SelectUserProfiles()) {
        self.apiClient = apiClient
        self.userProfiles = userProfiles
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
    
    /// The name to show: a found person's comes from the profile, which may load after the search.
    func name(of person: SelectStartChatPerson) -> String {
        guard person.nick != nil else { return person.name }
        return userProfiles.name(of: person.userID) ?? person.name
    }
    
    func avatarURL(of person: SelectStartChatPerson) -> URL? {
        userProfiles.avatarURL(of: person.userID)
    }
    
    /// Loads the photo and the nick of a contact once their row shows. A failure is asked again next time.
    func loadDetails(of person: SelectStartChatPerson) async {
        guard requestedDetails.insert(person.userID).inserted else { return }
        await userProfiles.load([person.userID])
        if case let .success(profile) = await apiClient.profile(userID: person.userID) {
            contactNicks[person.userID] = profile.nick
        } else {
            requestedDetails.remove(person.userID)
        }
    }
    
    // MARK: - Private
    
    private func syncContacts() async {
        contactsState = .syncing
        let contacts = await contactsStore.contacts()
        switch await contactsService.match(contacts) {
        case .success(let match):
            contactsOnSelect = match.onSelect.map { SelectStartChatPerson(userID: $0.userID, name: $0.contact.name, nick: nil, canMessage: true) }
            contactsNotOnSelect = match.notOnSelect
        case .failure(let error):
            MXLog.error("Matching the contacts failed: \(error)")
            contactsNotOnSelect = contacts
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
            var people: [SelectPersonResult] = []
            if case let .success(results) = await apiClient.searchPeople(query: query, limit: 20) {
                people = results
                // The search gives only nicks.
                await userProfiles.load(people.map(\.userID))
            }
            guard !Task.isCancelled else { return }
            searchResults = people.map {
                SelectStartChatPerson(userID: $0.userID, name: "@\($0.nick)", nick: $0.nick, canMessage: $0.canMessage)
            }
            isSearching = false
        }
    }
}
