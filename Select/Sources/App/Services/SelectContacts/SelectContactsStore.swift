//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Contacts

/// The phone's address book through `CNContactStore`.
final class SelectContactsStore: SelectContactsStoreProtocol {
    private let store = CNContactStore()
    
    var access: SelectContactsAccess {
        switch CNContactStore.authorizationStatus(for: .contacts) {
        case .notDetermined: .notDetermined
        case .authorized, .limited: .authorized
        case .denied, .restricted: .denied
        @unknown default: .denied
        }
    }
    
    func requestAccess() async -> Bool {
        await (try? store.requestAccess(for: .contacts)) ?? false
    }
    
    func contacts() async -> [SelectDeviceContact] {
        let keys = [CNContactGivenNameKey, CNContactFamilyNameKey, CNContactPhoneNumbersKey] as [CNKeyDescriptor]
        var contacts: [SelectDeviceContact] = []
        try? store.enumerateContacts(with: CNContactFetchRequest(keysToFetch: keys)) { contact, _ in
            let phones = contact.phoneNumbers.map(\.value.stringValue)
            guard !phones.isEmpty else { return }
            let name = [contact.givenName, contact.familyName].filter { !$0.isEmpty }.joined(separator: " ")
            contacts.append(SelectDeviceContact(id: contact.identifier, name: name.isEmpty ? phones[0] : name, phones: phones))
        }
        return contacts.sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
    }
}

/// A fixed address book for the test roots and previews.
final class SelectFixedContactsStore: SelectContactsStoreProtocol {
    var access: SelectContactsAccess
    let fixture: [SelectDeviceContact]
    
    init(access: SelectContactsAccess, contacts: [SelectDeviceContact] = SelectFixedContactsStore.sample) {
        self.access = access
        fixture = contacts
    }
    
    func requestAccess() async -> Bool {
        access = .authorized
        return true
    }
    
    func contacts() async -> [SelectDeviceContact] {
        access == .authorized ? fixture : []
    }
    
    static let sample = [SelectDeviceContact(id: "1", name: "Елена Новикова", phones: ["+7 916 111-22-33"]),
                         SelectDeviceContact(id: "2", name: "Артём Федотов", phones: ["8 (916) 222-33-44"]),
                         SelectDeviceContact(id: "3", name: "Наталья Кузьмина", phones: ["+7 916 333-44-55"])]
}
