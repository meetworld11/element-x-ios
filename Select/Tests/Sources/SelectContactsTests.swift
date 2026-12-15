//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Foundation
import Testing

struct SelectContactsServiceTests {
    @Test("Address book numbers become E.164 by the user's country; unusable ones are skipped",
          arguments: [("+7 916 111-22-33", "+79161112233"),
                      ("8 (916) 222-33-44", "+79162223344"),
                      ("79163334455", "+79163334455"),
                      ("916 444-55-66", "+79164445566"),
                      ("00 44 7700 900123", "+447700900123"),
                      ("123", nil)])
    func e164(phone: String, expected: String?) {
        #expect(SelectContactsService.e164(phone, defaultCountry: .russia) == expected)
    }
    
    @Test("Only the HMAC-SHA256 of a number with the pepper is sent")
    func hash() {
        // HMAC-SHA256(key "pepper", "+79161112233"), computed independently with openssl.
        #expect(SelectContactsService.hash("+79161112233", pepper: Data("pepper".utf8)) == Self.expectedHash)
    }
    
    @Test("Matching goes in batches with the pepper version and splits the address book")
    func match() async throws {
        let apiClient = SelectAPIClientMock(.existingUser)
        let configuration = SelectContract.response(SelectContactsConfiguration.self, of: .contactsConfiguration)
        let elenaHash = SelectContactsService.hash("+79161112233", pepper: configuration.pepper)
        apiClient.matchContactsPepperVersionHashesClosure = { _, hashes in
            .success(hashes.contains(elenaHash) ? [SelectContactMatch(hash: elenaHash, userID: "@elena:select.test")] : [])
        }
        let service = SelectContactsService(apiClient: apiClient, defaultCountry: .russia)
        let contacts = [SelectDeviceContact(id: "1", name: "Елена", phones: ["+7 916 111-22-33"]),
                        SelectDeviceContact(id: "2", name: "Артём", phones: ["8 916 222-33-44"])]
        
        let match = try await service.match(contacts).get()
        
        #expect(match.onSelect.map(\.userID) == ["@elena:select.test"])
        #expect(match.notOnSelect.map(\.name) == ["Артём"])
        #expect(apiClient.matchContactsPepperVersionHashesReceivedArguments?.pepperVersion == configuration.pepperVersion)
        #expect(!match.isRateLimited)
    }
    
    @Test("A big address book goes in several requests; the daily limit stops and leaves the rest for later")
    func batchesAndRateLimit() async throws {
        let apiClient = SelectAPIClientMock(.existingUser)
        var calls = 0
        apiClient.matchContactsPepperVersionHashesClosure = { _, hashes in
            calls += 1
            #expect(hashes.count <= SelectContactsService.batchSize)
            return calls == 1 ? .success([]) : .failure(SelectContract.error(of: .matchContacts, status: 429, example: "otpRateLimited"))
        }
        let contacts = (0..<1200).map { SelectDeviceContact(id: "\($0)", name: "\($0)", phones: [String(format: "+7916%07d", $0)]) }
        
        let match = try await SelectContactsService(apiClient: apiClient, defaultCountry: .russia).match(contacts).get()
        
        #expect(calls == 2)
        #expect(match.isRateLimited)
        #expect(match.notOnSelect.count == 1200)
    }
    
    // MARK: - Helpers
    
    private static let expectedHash = "d052171638c1c21025726da4da8c7be01e69b44c818b6029d429cd6632e95449"
}

struct SelectStartChatModelTests {
    @Test("Allowing access syncs the contacts; refusing shows the denied state")
    func access() async {
        let allowing = SelectStartChatModel(apiClient: SelectAPIClientMock(.existingUser), contactsStore: SelectFixedContactsStore(access: .notDetermined), defaultCountry: .russia)
        #expect(allowing.contactsState == .notRequested)
        await allowing.requestAccess()
        #expect(allowing.contactsState == .loaded)
        #expect(allowing.notOnSelect.count + allowing.onSelect.count == SelectFixedContactsStore.sample.count)
        
        let denied = SelectStartChatModel(apiClient: SelectAPIClientMock(.existingUser), contactsStore: SelectFixedContactsStore(access: .denied), defaultCountry: .russia)
        #expect(denied.contactsState == .denied)
    }
    
    @Test("The nick search shows who can't be messaged")
    func search() async throws {
        let apiClient = SelectAPIClientMock(.existingUser)
        let person = SelectContract.response(SelectPeopleResponse.self, of: .searchPeople).results[0]
        apiClient.searchPeopleQueryLimitReturnValue = .success([SelectPersonResult(userID: person.userID, nick: person.nick, role: person.role,
                                                                                   matchedBy: .nick, canMessage: false)])
        let model = SelectStartChatModel(apiClient: apiClient, contactsStore: SelectFixedContactsStore(access: .denied), defaultCountry: .russia)
        
        model.query = "@" + person.nick
        try await deferFulfillment(model.observe(\.searchResults)) { !$0.isEmpty }.fulfill()
        
        #expect(apiClient.searchPeopleQueryLimitReceivedArguments?.query == person.nick)
        #expect(model.searchResults.first?.canMessage == false)
    }
}
