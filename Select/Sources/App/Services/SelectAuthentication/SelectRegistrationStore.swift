//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import KeychainAccess

/// An unfinished registration: the verified number's token and the steps done so far.
///
/// Kept until `completeRegistration` succeeds, so a killed app resumes at «Кто вы?» instead of a new code.
nonisolated struct SelectRegistrationDraft: Codable, Equatable, Sendable {
    let phone: String
    let token: SelectRegistrationToken
    var role: SelectSelfAssignedRole?
}

/// Where the unfinished registration lives between launches.
protocol SelectRegistrationStoreProtocol: AnyObject, Sendable {
    var draft: SelectRegistrationDraft? { get set }
}

/// The registration draft in the keychain: the token is a credential.
final class SelectKeychainRegistrationStore: SelectRegistrationStoreProtocol {
    private static let key = "registrationDraft"
    private let keychain: Keychain
    
    init(accessGroup: String) {
        keychain = Keychain(service: InfoPlistReader.main.baseBundleIdentifier + ".select.registration", accessGroup: accessGroup)
    }
    
    var draft: SelectRegistrationDraft? {
        get {
            guard let data = try? keychain.getData(Self.key) else { return nil }
            return try? SelectAPICoding.makeDecoder().decode(SelectRegistrationDraft.self, from: data)
        }
        set {
            do {
                if let newValue {
                    try keychain.set(SelectAPICoding.makeEncoder().encode(newValue), key: Self.key)
                } else {
                    try keychain.remove(Self.key)
                }
            } catch {
                MXLog.error("Failed storing the registration draft: \(error)")
            }
        }
    }
}

/// A registration draft in memory, for the test roots and unit tests.
final class SelectInMemoryRegistrationStore: SelectRegistrationStoreProtocol {
    var draft: SelectRegistrationDraft?
    
    init(draft: SelectRegistrationDraft? = nil) {
        self.draft = draft
    }
}
