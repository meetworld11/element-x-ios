//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import CryptoKit
import Foundation

/// A contact from the phone's address book.
nonisolated struct SelectDeviceContact: Equatable, Sendable, Identifiable {
    let id: String
    let name: String
    let phones: [String]
}

/// Whether Select may read the address book.
enum SelectContactsAccess: Equatable {
    case notDetermined
    case denied
    case authorized
}

/// The phone's address book.
protocol SelectContactsStoreProtocol: AnyObject, Sendable {
    var access: SelectContactsAccess { get }
    func requestAccess() async -> Bool
    func contacts() async -> [SelectDeviceContact]
}

/// The result of matching the address book with Select users.
struct SelectContactsMatch: Equatable {
    /// Contacts on Select, with their Matrix user ID.
    var onSelect: [(contact: SelectDeviceContact, userID: String)] = []
    /// Contacts not on Select (or not matched yet).
    var notOnSelect: [SelectDeviceContact] = []
    /// The backend's daily limit was hit; the rest is matched later.
    var isRateLimited = false
    
    static func == (lhs: SelectContactsMatch, rhs: SelectContactsMatch) -> Bool {
        lhs.onSelect.map(\.userID) == rhs.onSelect.map(\.userID) && lhs.onSelect.map(\.contact) == rhs.onSelect.map(\.contact)
            && lhs.notOnSelect == rhs.notOnSelect && lhs.isRateLimited == rhs.isRateLimited
    }
}

/// Finds which contacts use Select without sending their numbers: only HMAC-SHA256(pepper, E.164) leaves the phone.
struct SelectContactsService {
    /// How many hashes go in one `contacts/match` request.
    static let batchSize = 500
    
    let apiClient: SelectAPIClientProtocol
    /// The user's own country, for numbers written without a calling code.
    let defaultCountry: SelectCountry
    
    func match(_ contacts: [SelectDeviceContact]) async -> Result<SelectContactsMatch, SelectAPIError> {
        guard case let .success(configuration) = await apiClient.contactsConfiguration() else {
            return .failure(.serverUnavailable)
        }
        
        let contactsByHash = await Self.contactsByHash(contacts, defaultCountry: defaultCountry, pepper: configuration.pepper)
        var result = SelectContactsMatch()
        var matchedIDs: [String: String] = [:]
        let hashes = Array(contactsByHash.keys).sorted()
        for start in stride(from: 0, to: hashes.count, by: Self.batchSize) {
            let batch = Array(hashes[start..<min(start + Self.batchSize, hashes.count)])
            switch await apiClient.matchContacts(pepperVersion: configuration.pepperVersion, hashes: batch) {
            case .success(let matches):
                for match in matches {
                    if let contact = contactsByHash[match.hash] {
                        matchedIDs[contact.id] = match.userID
                    }
                }
            case .failure(.server(let error)) where error.code == .rateLimited:
                result.isRateLimited = true
            case .failure(let error):
                return .failure(error)
            }
            if result.isRateLimited {
                break
            }
        }
        
        for contact in contacts {
            if let userID = matchedIDs[contact.id] {
                result.onSelect.append((contact, userID))
            } else {
                result.notOnSelect.append(contact)
            }
        }
        return .success(result)
    }
    
    /// The contacts by the hash of each number, off the main actor: an address book can have thousands of them.
    @concurrent private nonisolated static func contactsByHash(_ contacts: [SelectDeviceContact],
                                                               defaultCountry: SelectCountry,
                                                               pepper: Data) async -> [String: SelectDeviceContact] {
        var contactsByHash: [String: SelectDeviceContact] = [:]
        for contact in contacts {
            for phone in contact.phones {
                guard let e164 = Self.e164(phone, defaultCountry: defaultCountry) else { continue }
                contactsByHash[Self.hash(e164, pepper: pepper)] = contact
            }
        }
        return contactsByHash
    }
    
    /// The hex HMAC-SHA256 of an E.164 number with the server's pepper.
    nonisolated static func hash(_ e164: String, pepper: Data) -> String {
        let code = HMAC<SHA256>.authenticationCode(for: Data(e164.utf8), using: SymmetricKey(data: pepper))
        return code.map { String(format: "%02x", $0) }.joined()
    }
    
    /// A number as typed in the address book, in E.164; `nil` when it can't be one.
    ///
    /// No phone-number library (D1): `+` keeps the code, `00` becomes `+`, a Russian or Kazakh trunk `8` becomes `+7`
    /// (11 digits from `7` already have it), otherwise the user's country code goes first.
    nonisolated static func e164(_ phone: String, defaultCountry: SelectCountry) -> String? {
        let trimmed = phone.trimmingCharacters(in: .whitespaces)
        var digits = trimmed.selectASCIIDigits
        if trimmed.hasPrefix("+") {
            // Already international.
        } else if digits.hasPrefix("00") {
            digits.removeFirst(2)
        } else if defaultCountry.dialCode == "7", digits.count == 11, digits.hasPrefix("8") {
            digits = "7" + digits.dropFirst()
        } else if defaultCountry.dialCode == "7", digits.count == 11, digits.hasPrefix("7") {
            // Already with the code, without the plus.
        } else {
            digits = defaultCountry.dialCode + digits
        }
        guard (8...15).contains(digits.count) else { return nil }
        return "+" + digits
    }
}
