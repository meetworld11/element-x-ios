//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Observation

/// «Кто может писать мне» (`PUT /me/dm-policy`): everyone, members of a shared group, or contacts only. «Только
/// контакты» needs the address book matched: at once, and again when the last match is older than 7 days (AC-C21).
@Observable
final class SelectDMPolicyModel {
    static let suiteName = "io.select.contacts"
    static let matchInterval: TimeInterval = 7 * 24 * 3600
    
    /// `nil` until it loads.
    private(set) var policy: SelectDMPolicy?
    private(set) var hasFailed = false
    
    @ObservationIgnored private let apiClient: SelectAPIClientProtocol
    @ObservationIgnored private let contactsStore: SelectContactsStoreProtocol
    @ObservationIgnored private let userDefaults: UserDefaults
    @ObservationIgnored private let lastMatchKey: String
    @ObservationIgnored private let now: () -> Date
    /// The last policy the server confirmed: a refused choice goes back to it.
    @ObservationIgnored private var savedPolicy: SelectDMPolicy?
    /// The choice to send once the request in flight is answered.
    @ObservationIgnored private var pendingPolicy: SelectDMPolicy?
    @ObservationIgnored private var saveTask: Task<Void, Never>?
    @ObservationIgnored private var saveCount = 0
    
    init(apiClient: SelectAPIClientProtocol,
         contactsStore: SelectContactsStoreProtocol,
         userID: String,
         userDefaults: UserDefaults = UserDefaults(suiteName: SelectDMPolicyModel.suiteName) ?? .standard,
         policy: SelectDMPolicy? = nil,
         now: @escaping () -> Date = { .now }) {
        self.policy = policy
        savedPolicy = policy
        self.apiClient = apiClient
        self.contactsStore = contactsStore
        self.userDefaults = userDefaults
        lastMatchKey = "lastMatch.\(userID)"
        self.now = now
    }
    
    func load() async {
        let previousSaveCount = saveCount
        switch await apiClient.dmPolicy() {
        case .success(let policy):
            // A choice saved meanwhile is newer than this answer.
            guard saveCount == previousSaveCount else { return }
            savedPolicy = policy
            if saveTask == nil {
                self.policy = policy
            }
        case .failure(let error):
            // A request cancelled with its screen didn't fail.
            guard !Task.isCancelled else { return }
            MXLog.error("Failed loading the DM policy: \(error)")
            hasFailed = true
        }
    }
    
    /// Shows the choice at once and saves it. Of the choices made during a request only the last one is sent after it.
    @discardableResult
    func select(_ policy: SelectDMPolicy) -> Task<Void, Never> {
        self.policy = policy
        pendingPolicy = policy
        let task = saveTask ?? Task { await savePendingPolicies() }
        saveTask = task
        return task
    }
    
    /// At session start: «Только контакты» stays current with the address book.
    func refreshIfNeeded() async {
        await load()
        guard policy == .contacts else { return }
        let lastMatch = userDefaults.object(forKey: lastMatchKey) as? Date ?? .distantPast
        if now().timeIntervalSince(lastMatch) > Self.matchInterval {
            await matchContacts()
        }
    }
    
    /// Back to the screen after the alert.
    func dismissFailure() {
        hasFailed = false
    }
    
    private func savePendingPolicies() async {
        let previousSaveCount = saveCount
        while let policy = pendingPolicy {
            pendingPolicy = nil
            var isSaved = false
            switch await apiClient.setDMPolicy(policy) {
            case .success(let saved):
                savedPolicy = saved
                saveCount += 1
                isSaved = true
            case .failure(let error):
                MXLog.error("Failed saving the DM policy: \(error)")
            }
            // A newer choice stays on the screen, and its own answer decides.
            if pendingPolicy == nil {
                self.policy = savedPolicy
                hasFailed = !isSaved
            }
        }
        saveTask = nil
        // Not a part of the save: it may wait for the user to allow the contacts.
        if saveCount != previousSaveCount, savedPolicy == .contacts {
            await matchContacts()
        }
    }
    
    private func matchContacts() async {
        if contactsStore.access != .authorized {
            guard await contactsStore.requestAccess() else { return }
        }
        let service = SelectContactsService(apiClient: apiClient, defaultCountry: .current)
        if case .success = await service.match(contactsStore.contacts()) {
            userDefaults.set(now(), forKey: lastMatchKey)
        }
    }
}
