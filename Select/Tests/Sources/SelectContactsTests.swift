//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Contacts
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
                      ("+٧ ٩١٦ ١١١-٢٢-٣٣", "+79161112233"),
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

struct SelectContactsStoreTests {
    @Test("A contact is called by the full name, a company by its own, and one with neither has none")
    func name() throws {
        let person = CNMutableContact()
        person.givenName = "Елена"
        person.familyName = "Новикова"
        let company = CNMutableContact()
        company.contactType = .organization
        company.organizationName = "Пекарня"
        
        // The order is the phone's.
        let name = try #require(SelectContactsStore.name(of: person))
        #expect(Set(name.components(separatedBy: " ")) == ["Елена", "Новикова"])
        #expect(SelectContactsStore.name(of: company) == "Пекарня")
        #expect(SelectContactsStore.name(of: CNMutableContact()) == nil)
    }
}

struct SelectStartChatModelTests {
    @Test("Allowing access syncs the contacts; refusing shows the denied state")
    func access() async {
        let allowing = SelectStartChatModel(apiClient: SelectAPIClientMock(.existingUser), contactsStore: SelectFixedContactsStore(access: .notDetermined), defaultCountry: .russia)
        #expect(allowing.contactsState == .notRequested)
        await allowing.requestAccess()
        #expect(allowing.contactsState == .loaded)
        #expect(allowing.contactsNotOnSelect.count + allowing.contactsOnSelect.count == SelectFixedContactsStore.sample.count)
        
        let denied = SelectStartChatModel(apiClient: SelectAPIClientMock(.existingUser), contactsStore: SelectFixedContactsStore(access: .denied), defaultCountry: .russia)
        #expect(denied.contactsState == .denied)
    }
    
    @Test("A contact gets the nick once the row shows; a failure is asked again")
    func contactDetails() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        let profile = SelectContract.response(SelectProfile.self, of: .profile)
        let model = SelectStartChatModel(apiClient: apiClient, contactsStore: SelectFixedContactsStore(access: .denied), defaultCountry: .russia)
        let person = SelectStartChatPerson(userID: "@elena:select.test", name: "Елена", nick: nil, canMessage: true)
        
        apiClient.profileUserIDReturnValue = .failure(.network)
        await model.loadDetails(of: person)
        #expect(model.contactNicks.isEmpty)
        
        apiClient.profileUserIDReturnValue = .success(profile)
        await model.loadDetails(of: person)
        await model.loadDetails(of: person)
        #expect(model.contactNicks == [person.userID: profile.nick])
        #expect(apiClient.profileUserIDCallsCount == 2)
    }
    
    @Test("The nick search shows the name from the profile, the nick without one, and who can't be messaged")
    func search() async throws {
        let apiClient = SelectAPIClientMock(.existingUser)
        let person = SelectContract.response(SelectPeopleResponse.self, of: .searchPeople).results[0]
        apiClient.searchPeopleQueryLimitReturnValue = .success([SelectPersonResult(userID: person.userID, nick: person.nick, role: person.role,
                                                                                   matchedBy: .nick, canMessage: false),
                                                                SelectPersonResult(userID: "@nameless:select.test", nick: "nameless", role: person.role,
                                                                                   matchedBy: .nick, canMessage: true)])
        let model = SelectStartChatModel(apiClient: apiClient, contactsStore: SelectFixedContactsStore(access: .denied), defaultCountry: .russia,
                                         userProfiles: SelectUserProfiles(profiles: [UserProfile(userID: person.userID, displayName: "Ольга Соколова")]))
        
        model.query = "@" + person.nick
        try await deferFulfillment(model.observe(\.searchResults)) { !$0.isEmpty }.fulfill()
        
        #expect(apiClient.searchPeopleQueryLimitReceivedArguments?.query == person.nick)
        #expect(model.searchResults.map(model.name(of:)) == ["Ольга Соколова", "@nameless"])
        #expect(model.searchResults.map(\.canMessage) == [false, true])
    }
    
    @Test("A profile that an earlier search still loads replaces the nick once it comes")
    func lateProfile() async throws {
        let apiClient = SelectAPIClientMock(.existingUser)
        let person = SelectContract.response(SelectPeopleResponse.self, of: .searchPeople).results[0]
        apiClient.searchPeopleQueryLimitReturnValue = .success([person])
        let clientProxy = ClientProxyMock(.init(userID: "@alice:select.test"))
        let (profiles, profileContinuation) = AsyncStream<UserProfile>.makeStream()
        let (requests, requestContinuation) = AsyncStream<String>.makeStream()
        clientProxy.profileForClosure = { userID in
            requestContinuation.yield(userID)
            for await profile in profiles {
                return .success(profile)
            }
            return .failure(.forbiddenAccess)
        }
        let userProfiles = SelectUserProfiles(clientProxy: clientProxy)
        let model = SelectStartChatModel(apiClient: apiClient, contactsStore: SelectFixedContactsStore(access: .denied), defaultCountry: .russia,
                                         userProfiles: userProfiles)
        let requested = deferFulfillment(requests) { $0 == person.userID }
        async let earlierLoad: Void = userProfiles.load([person.userID])
        try await requested.fulfill()
        
        model.query = person.nick
        try await deferFulfillment(model.observe(\.searchResults)) { !$0.isEmpty }.fulfill()
        #expect(model.searchResults.map(model.name(of:)) == ["@\(person.nick)"])
        
        profileContinuation.yield(UserProfile(userID: person.userID, displayName: "Ольга Соколова"))
        await earlierLoad
        #expect(model.searchResults.map(model.name(of:)) == ["Ольга Соколова"])
    }
}
