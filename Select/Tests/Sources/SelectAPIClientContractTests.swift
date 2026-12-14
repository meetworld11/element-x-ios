//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Foundation
import Testing

/// AC-S2: the client covers the backend contract and every contract example goes through it.
struct SelectAPIClientContractTests {
    @Test
    func everyContractOperationIsImplementedOrExcluded() throws {
        let exclusions = try Self.loadExclusions()
        let implemented = Set(SelectAPIOperation.allCases.map(\.rawValue))
        let contract = Set(SelectContract.operations.map(\.id))
        
        #expect(contract.subtracting(implemented).subtracting(exclusions).isEmpty, "Neither in the client nor excluded")
        #expect(implemented.subtracting(contract).isEmpty, "Implemented but not in the contract")
        #expect(exclusions.subtracting(contract).isEmpty, "Excluded but not in the contract")
        #expect(exclusions.isDisjoint(with: implemented), "Both implemented and excluded")
    }
    
    @Test(arguments: SelectAPIOperation.allCases)
    func operationMatchesTheContract(_ operation: SelectAPIOperation) throws {
        let contract = try #require(SelectContract.operations.first { $0.id == operation.rawValue })
        
        #expect(operation.method == contract.method)
        #expect(operation.pathTemplate == contract.path)
        #expect(operation.requiresAuthentication == contract.isAuthenticated)
    }
    
    @Test(arguments: SelectAPIOperation.allCases)
    func everyResponseExampleGoesThroughTheClient(_ operation: SelectAPIOperation) async throws {
        let contract = try #require(SelectContract.operations.first { $0.id == operation.rawValue })
        
        for response in contract.responses {
            let isSuccess = (200..<300).contains(response.status)
            // A success without examples has no body (204, 202) or a file; errors without examples have nothing to check.
            let examples: [SelectContract.Example?] = response.examples.isEmpty ? (isSuccess ? [nil] : []) : response.examples
            for example in examples {
                let label = "\(operation.rawValue) \(response.status) \(example?.name ?? "no body")"
                let transport = SelectHTTPTransportMock.answering(status: response.status, body: example.map { Data($0.json.utf8) } ?? Data())
                
                let result = await Self.invoke(operation, on: Self.makeClient(transport: transport))
                
                if isSuccess {
                    #expect(throws: Never.self, "\(label)") { try result.get() }
                } else {
                    let expectedCode = try JSONDecoder().decode(ErrorBody.self, from: Data(#require(example).json.utf8)).code
                    guard case .failure(.server(let error)) = result else {
                        Issue.record("\(label): expected a server error, got \(result)")
                        continue
                    }
                    #expect(error.status == response.status, "\(label)")
                    #expect(error.code.rawValue == expectedCode, "\(label)")
                }
            }
        }
    }
    
    @Test(arguments: SelectAPIOperation.allCases)
    func requestFollowsTheContract(_ operation: SelectAPIOperation) async throws {
        let contract = try #require(SelectContract.operations.first { $0.id == operation.rawValue })
        let transport = SelectHTTPTransportMock.answering(status: 500, body: Data())
        
        _ = await Self.invoke(operation, on: Self.makeClient(transport: transport))
        
        let request = try #require(transport.responseForReceivedRequest)
        let url = try #require(request.url)
        #expect(request.httpMethod == contract.method)
        #expect(url.path(percentEncoded: true).wholeMatch(of: Self.pathPattern(contract.path)) != nil, "\(url.path(percentEncoded: true))")
        #expect((request.value(forHTTPHeaderField: "Authorization") == "Bearer token") == contract.isAuthenticated)
        let sentQuery = Set(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.map(\.name) ?? [])
        #expect(sentQuery.isSubset(of: contract.queryParameters), "\(sentQuery) ⊄ \(contract.queryParameters)")
        if let requestExample = contract.requestExamples.first {
            let body = try #require(request.httpBody)
            let sent = try JSONDecoder().decode(SelectJSONValue.self, from: body)
            let expected = try JSONDecoder().decode(SelectJSONValue.self, from: Data(requestExample.json.utf8))
            #expect(sent == expected)
        }
    }
    
    @Test
    func everyRequestExampleEncodesBackToItself() throws {
        let encoder = SelectAPICoding.makeEncoder()
        let decoder = SelectAPICoding.makeDecoder()
        for example in SelectContract.operation(.createGroup).requestExamples {
            let request = try decoder.decode(SelectCreateGroupRequest.self, from: Data(example.json.utf8))
            let encoded = try JSONDecoder().decode(SelectJSONValue.self, from: encoder.encode(request))
            #expect(try encoded == JSONDecoder().decode(SelectJSONValue.self, from: Data(example.json.utf8)), "\(example.name)")
        }
    }
    
    // MARK: - Helpers
    
    private struct ErrorBody: Decodable {
        let code: String
    }
    
    private static func makeClient(transport: SelectHTTPTransportMock) -> SelectAPIClient {
        let serviceDiscovery = SelectServiceDiscoveryMock()
        serviceDiscovery.backendBaseURLReturnValue = .success(URL(string: "https://api.select.test")!)
        return SelectAPIClient(serviceDiscovery: serviceDiscovery, transport: transport) { "token" }
    }
    
    /// `{name}` in a contract path matches one percent-encoded segment.
    private static func pathPattern(_ template: String) -> Regex<Substring> {
        let pattern = template.replacing(/\{[A-Za-z]+\}/, with: "[^/]+")
        return try! Regex(pattern) // swiftlint:disable:this force_try
    }
    
    private static func loadExclusions() throws -> Set<String> {
        let url = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../Docs/contract-exclusions.txt")
        let lines = try String(contentsOf: url, encoding: .utf8).split(separator: "\n")
        return Set(lines.compactMap { line in
            let id = line.split(separator: "#", maxSplits: 1, omittingEmptySubsequences: false)[0].trimmingCharacters(in: .whitespaces)
            return id.isEmpty ? nil : id
        })
    }
    
    /// Calls the client method of `operation` with the values of its request example and every query parameter set.
    private static func invoke(_ operation: SelectAPIOperation, on client: SelectAPIClient) async -> Result<Void, SelectAPIError> {
        let requestID = "5b0f8a52-1f3e-4a8e-9a39-2a7c3c1d9e10"
        let reauthRequestID = "0c8e3a1d-7b2f-4c4e-8f10-6a9b5d2e1f34"
        let anna = "@uaaaaaaaaaaaaaaaaaaaa:select.test"
        let max = "@ubbbbbbbbbbbbbbbbbbbb:select.test"
        let groupID = "3f6c2b1e-8d4a-4f0b-9c7e-1a2b3c4d5e6f"
        let complaintID = "9a8b7c6d-5e4f-4a3b-8c2d-1e0f9a8b7c6d"
        
        switch operation {
        case .requestOTP:
            return await client.requestOTP(phone: "+447700900123").map { _ in }
        case .otpStatus:
            return await client.otpStatus(requestID: requestID).map { _ in }
        case .verifyOTP:
            return await client.verifyOTP(requestID: requestID, code: "000000").map { _ in }
        case .completeRegistration:
            let request = SelectRegistrationRequest(registrationToken: "rt_9W1cQ0b6m3Jx2fYkzS7dLp4vNh8aE5uT",
                                                    role: .model,
                                                    nick: "anna_k",
                                                    displayName: "Анна",
                                                    cityID: "moscow",
                                                    birthDate: SelectCalendarDate(year: 1999, month: 4, day: 12),
                                                    consents: [SelectConsent(type: .personalDataProcessing, version: "2026-12-01"),
                                                               SelectConsent(type: .phonePublication, version: "2026-12-01")])
            return await client.completeRegistration(request).map { _ in }
        case .requestReauth:
            return await client.requestReauth().map { _ in }
        case .verifyReauth:
            return await client.verifyReauth(requestID: reauthRequestID, code: "000000").map { _ in }
        case .profile:
            return await client.profile(userID: anna).map { _ in }
        case .updateMyProfile:
            return await client.updateMyProfile(SelectProfileUpdate(nick: "anna_k2"))
                .map { _ in }
        case .deleteMe:
            return await client.deleteMe(reauthCode: "ra_Q2xhdWRlUmVhdXRoQ29kZUV4YW1wbGU")
        case .dmPolicy:
            return await client.dmPolicy().map { _ in }
        case .setDMPolicy:
            return await client.setDMPolicy(.contacts).map { _ in }
        case .roles:
            return await client.roles(userIDs: [anna, max]).map { _ in }
        case .cities:
            return await client.cities().map { _ in }
        case .myCities:
            return await client.myCities().map { _ in }
        case .setMyCities:
            return await client.setMyCities(["moscow"]).map { _ in }
        case .groups:
            return await client.groups(cityID: "moscow", query: "клуб", cursor: "c", limit: 30).map { _ in }
        case .createGroup:
            let request = SelectCreateGroupRequest(kind: .closed,
                                                   name: "Москва · закрытый клуб",
                                                   cityID: "moscow",
                                                   description: "Встречи по пятницам",
                                                   cover: URL(string: "mxc://select.test/AbCdEf123"))
            return await client.createGroup(request).map { _ in }
        case .group:
            return await client.group(id: groupID).map { _ in }
        case .updateGroup:
            return await client.updateGroup(id: groupID, cityID: "dubai").map { _ in }
        case .myGroups:
            return await client.myGroups().map { _ in }
        case .myRequests:
            return await client.myRequests().map { _ in }
        case .contactsConfiguration:
            return await client.contactsConfiguration().map { _ in }
        case .matchContacts:
            return await client.matchContacts(pepperVersion: 1, hashes: ["5e884898da28047151d0e56f8dc6292773603d0d6aabbdd62a11ef721d1542d8"]).map { _ in }
        case .searchPeople:
            return await client.searchPeople(query: "max", limit: 30).map { _ in }
        case .createComplaint:
            return await client.createComplaint(SelectComplaintRequest(targetUserID: max, reason: "spam"), attachments: []).map { _ in }
        case .adminUsers:
            return await client.adminUsers(query: "anna", role: .model, status: .active, cursor: "c", limit: 30).map { _ in }
        case .adminUser:
            return await client.adminUser(id: max).map { _ in }
        case .adminSetUserRole:
            return await client.adminSetUserRole(userID: max, role: .manager).map { _ in }
        case .adminBlockUser:
            return await client.adminBlockUser(id: max, reason: "Спам в группах").map { _ in }
        case .adminUnblockUser:
            return await client.adminUnblockUser(id: max).map { _ in }
        case .adminComplaints:
            return await client.adminComplaints(status: .new, cursor: "c", limit: 30).map { _ in }
        case .adminComplaint:
            return await client.adminComplaint(id: complaintID).map { _ in }
        case .adminUpdateComplaint:
            return await client.adminUpdateComplaint(id: complaintID, status: .resolved, resolution: "Пользователь заблокирован").map { _ in }
        case .adminComplaintAttachment:
            return await client.adminComplaintAttachment(complaintID: complaintID, attachmentID: "2b3c4d5e-6f70-4812-9a3b-4c5d6e7f8091").map { _ in }
        case .adminAuditLog:
            return await client.adminAuditLog(actorID: anna, cursor: "c", limit: 30).map { _ in }
        case .adminSettings:
            return await client.adminSettings().map { _ in }
        case .adminUpdateSettings:
            return await client.adminUpdateSettings(SelectPlatformSettings(otpPerIPPerHour: 200)).map { _ in }
        case .adminCities:
            return await client.adminCities().map { _ in }
        case .adminCreateCity:
            return await client.adminCreateCity(id: "tbilisi", name: "Тбилиси", visible: false).map { _ in }
        case .adminUpdateCity:
            return await client.adminUpdateCity(id: "tbilisi", name: nil, visible: true).map { _ in }
        case .adminAssignGroupAdmin:
            return await client.adminAssignGroupAdmin(groupID: groupID, userID: "@ucccccccccccccccccccc:select.test")
        case .adminRemoveGroupMember:
            return await client.adminRemoveGroupMember(groupID: groupID, userID: max, reason: "Нарушение правил группы")
        case .adminShutdownRoom:
            return await client.adminShutdownRoom(roomID: "!Abc123DefGhi456:select.test", reason: "Мошенничество")
        }
    }
}

extension SelectHTTPTransportMock {
    /// A transport that answers every request with `status` and `body`, keeping the last request.
    static func answering(status: Int, body: Data, headers: [String: String] = [:]) -> SelectHTTPTransportMock {
        let transport = SelectHTTPTransportMock()
        transport.responseForClosure = { request in
            (body, HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: "HTTP/1.1", headerFields: headers)!)
        }
        return transport
    }
}
