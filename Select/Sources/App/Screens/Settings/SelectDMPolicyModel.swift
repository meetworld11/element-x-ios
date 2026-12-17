//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Observation

/// «Кто может писать мне» (`PUT /me/dm-policy`): everyone, members of a shared group, or contacts only. «Только
/// контакты» needs the address book matched: at once, and again when the last match is older than 7 days (AC-C21).
@MainActor @Observable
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
    
    init(apiClient: SelectAPIClientProtocol,
         contactsStore: SelectContactsStoreProtocol,
         userID: String,
         userDefaults: UserDefaults = UserDefaults(suiteName: SelectDMPolicyModel.suiteName) ?? .standard,
         policy: SelectDMPolicy? = nil,
         now: @escaping () -> Date = { .now }) {
        self.policy = policy
        self.apiClient = apiClient
        self.contactsStore = contactsStore
        self.userDefaults = userDefaults
        lastMatchKey = "lastMatch.\(userID)"
        self.now = now
    }
    
    func load() async {
        switch await apiClient.dmPolicy() {
        case .success(let policy):
            self.policy = policy
        case .failure(let error):
            MXLog.error("Failed loading the DM policy: \(error)")
            hasFailed = true
        }
    }
    
    func select(_ policy: SelectDMPolicy) async {
        let previous = self.policy
        self.policy = policy
        switch await apiClient.setDMPolicy(policy) {
        case .success(let saved):
            self.policy = saved
            hasFailed = false
            if saved == .contacts {
                await matchContacts()
            }
        case .failure(let error):
            MXLog.error("Failed saving the DM policy: \(error)")
            self.policy = previous
            hasFailed = true
        }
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
