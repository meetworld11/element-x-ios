//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// The Select backend client: `URLSession` + `Codable`, authorised by the Matrix access token.
///
/// The base URL comes from `SelectServiceDiscovery`; operations of the contract are described by `SelectAPIOperation`.
final nonisolated class SelectAPIClient: SelectAPIClientProtocol {
    private let serviceDiscovery: SelectServiceDiscoveryProtocol
    private let transport: SelectHTTPTransportProtocol
    private let accessToken: @Sendable () -> String?
    
    /// - Parameters:
    ///   - serviceDiscovery: Finds the backend base URL.
    ///   - transport: Sends the requests.
    ///   - accessToken: The current Matrix access token, `nil` without a session (sign-in only). Called off the main actor.
    init(serviceDiscovery: SelectServiceDiscoveryProtocol,
         transport: SelectHTTPTransportProtocol = URLSession.shared,
         accessToken: @escaping @Sendable () -> String?) {
        self.serviceDiscovery = serviceDiscovery
        self.transport = transport
        self.accessToken = accessToken
    }
    
    // MARK: Sign-in and registration
    
    func requestOTP(phone: String) async -> Result<SelectOTPChallenge, SelectAPIError> {
        await send(Request(.requestOTP, body: ["phone": phone]))
    }
    
    func otpStatus(requestID: String) async -> Result<SelectOTPStatus, SelectAPIError> {
        await send(Request(.otpStatus, path: ["requestId": requestID]))
            .map { (response: SelectOTPStatusResponse) in response.status }
    }
    
    func verifyOTP(requestID: String, code: String) async -> Result<SelectOTPVerification, SelectAPIError> {
        await send(Request(.verifyOTP, body: CodeSubmission(requestID: requestID, code: code)))
    }
    
    func completeRegistration(_ request: SelectRegistrationRequest) async -> Result<SelectLoginToken, SelectAPIError> {
        await send(Request(.completeRegistration, body: request))
    }
    
    func requestReauth() async -> Result<SelectOTPChallenge, SelectAPIError> {
        await send(Request(.requestReauth))
    }
    
    func verifyReauth(requestID: String, code: String) async -> Result<SelectReauthCode, SelectAPIError> {
        await send(Request(.verifyReauth, body: CodeSubmission(requestID: requestID, code: code)))
    }
    
    // MARK: Profile
    
    func profile(userID: String) async -> Result<SelectProfile, SelectAPIError> {
        await send(Request(.profile, path: ["userId": userID]))
    }
    
    func updateMyProfile(_ update: SelectProfileUpdate) async -> Result<SelectProfile, SelectAPIError> {
        await send(Request(.updateMyProfile, body: update))
    }
    
    func deleteMe(reauthCode: String) async -> Result<Void, SelectAPIError> {
        await sendWithoutContent(Request(.deleteMe, headers: ["X-Reauth-Code": reauthCode]))
    }
    
    func dmPolicy() async -> Result<SelectDMPolicy, SelectAPIError> {
        await send(Request(.dmPolicy)).map { (body: SelectDMPolicyBody) in body.policy }
    }
    
    func setDMPolicy(_ policy: SelectDMPolicy) async -> Result<SelectDMPolicy, SelectAPIError> {
        await send(Request(.setDMPolicy, body: SelectDMPolicyBody(policy: policy))).map { (body: SelectDMPolicyBody) in body.policy }
    }
    
    func roles(userIDs: [String]) async -> Result<[SelectUserRole], SelectAPIError> {
        // `style: form, explode: false`: one comma-separated parameter.
        await send(Request(.roles, query: ["user_ids": userIDs.joined(separator: ",")]))
            .map { (response: SelectRolesResponse) in response.roles }
    }
    
    // MARK: Cities
    
    func cities() async -> Result<[SelectCity], SelectAPIError> {
        await send(Request(.cities)).map { (response: SelectCitiesResponse) in response.cities }
    }
    
    func myCities() async -> Result<[String], SelectAPIError> {
        await send(Request(.myCities)).map { (body: SelectMyCitiesBody) in body.cityIDs }
    }
    
    func setMyCities(_ cityIDs: [String]) async -> Result<[String], SelectAPIError> {
        await send(Request(.setMyCities, body: SelectMyCitiesBody(cityIDs: cityIDs))).map { (body: SelectMyCitiesBody) in body.cityIDs }
    }
    
    // MARK: Groups
    
    func groups(cityID: String?, query: String?, cursor: String?, limit: Int?) async -> Result<SelectGroupPage, SelectAPIError> {
        await send(Request(.groups, query: ["city": cityID, "q": query, "cursor": cursor, "limit": limit.map(String.init)]))
    }
    
    func createGroup(_ request: SelectCreateGroupRequest) async -> Result<SelectCreatedGroup, SelectAPIError> {
        await send(Request(.createGroup, body: request))
    }
    
    func group(id: String) async -> Result<SelectGroup, SelectAPIError> {
        await send(Request(.group, path: ["groupId": id]))
    }
    
    func updateGroup(id: String, cityID: String) async -> Result<SelectGroup, SelectAPIError> {
        await send(Request(.updateGroup, path: ["groupId": id], body: ["cityId": cityID]))
    }
    
    func myGroups() async -> Result<[SelectGroupSummary], SelectAPIError> {
        await send(Request(.myGroups)).map { (response: SelectGroupsResponse) in response.groups }
    }
    
    func myRequests() async -> Result<[SelectJoinRequest], SelectAPIError> {
        await send(Request(.myRequests)).map { (response: SelectJoinRequestsResponse) in response.requests }
    }
    
    // MARK: People
    
    func contactsConfiguration() async -> Result<SelectContactsConfiguration, SelectAPIError> {
        await send(Request(.contactsConfiguration))
    }
    
    func matchContacts(pepperVersion: Int, hashes: [String]) async -> Result<[SelectContactMatch], SelectAPIError> {
        await send(Request(.matchContacts, body: ContactHashes(pepperVersion: pepperVersion, hashes: hashes)))
            .map { (response: SelectContactMatchesResponse) in response.matches }
    }
    
    func searchPeople(query: String, limit: Int?) async -> Result<[SelectPersonResult], SelectAPIError> {
        await send(Request(.searchPeople, query: ["q": query, "limit": limit.map(String.init)]))
            .map { (response: SelectPeopleResponse) in response.results }
    }
    
    // MARK: Complaints
    
    @concurrent func createComplaint(_ complaint: SelectComplaintRequest, attachments: [SelectComplaintAttachmentUpload]) async -> Result<String, SelectAPIError> {
        let multipart: MultipartBody
        do {
            multipart = try MultipartBody(complaint: complaint, attachments: attachments)
        } catch {
            MXLog.error("Failed encoding a Select complaint: \(error)")
            return .failure(.invalidResponse)
        }
        return await send(Request(.createComplaint, body: multipart.data, contentType: multipart.contentType))
            .map { (response: SelectCreatedComplaint) in response.complaintID }
    }
    
    // MARK: Administration
    
    func adminUsers(query: String?, role: SelectPlatformRole?, status: SelectAdminUserStatus?, cursor: String?, limit: Int?) async -> Result<SelectAdminUserPage, SelectAPIError> {
        await send(Request(.adminUsers, query: ["q": query, "role": role?.rawValue, "status": status?.rawValue, "cursor": cursor, "limit": limit.map(String.init)]))
    }
    
    func adminUser(id: String) async -> Result<SelectAdminUser, SelectAPIError> {
        await send(Request(.adminUser, path: ["userId": id]))
    }
    
    func adminSetUserRole(userID: String, role: SelectSelfAssignedRole) async -> Result<SelectAdminUser, SelectAPIError> {
        await send(Request(.adminSetUserRole, path: ["userId": userID], body: ["role": role.rawValue]))
    }
    
    func adminBlockUser(id: String, reason: String) async -> Result<SelectAdminUser, SelectAPIError> {
        await send(Request(.adminBlockUser, path: ["userId": id], body: ["reason": reason]))
    }
    
    func adminUnblockUser(id: String) async -> Result<SelectAdminUser, SelectAPIError> {
        await send(Request(.adminUnblockUser, path: ["userId": id]))
    }
    
    func adminComplaints(status: SelectComplaintStatus?, cursor: String?, limit: Int?) async -> Result<SelectComplaintPage, SelectAPIError> {
        await send(Request(.adminComplaints, query: ["status": status?.rawValue, "cursor": cursor, "limit": limit.map(String.init)]))
    }
    
    func adminComplaint(id: String) async -> Result<SelectComplaint, SelectAPIError> {
        await send(Request(.adminComplaint, path: ["complaintId": id]))
    }
    
    func adminUpdateComplaint(id: String, status: SelectComplaintStatus, resolution: String?) async -> Result<SelectComplaint, SelectAPIError> {
        await send(Request(.adminUpdateComplaint, path: ["complaintId": id], body: ComplaintUpdate(status: status, resolution: resolution)))
    }
    
    func adminComplaintAttachment(complaintID: String, attachmentID: String) async -> Result<Data, SelectAPIError> {
        await perform(Request(.adminComplaintAttachment, path: ["complaintId": complaintID, "attachmentId": attachmentID]))
            .map(\.data)
    }
    
    func adminAuditLog(actorID: String?, cursor: String?, limit: Int?) async -> Result<SelectAuditLogPage, SelectAPIError> {
        await send(Request(.adminAuditLog, query: ["actorId": actorID, "cursor": cursor, "limit": limit.map(String.init)]))
    }
    
    func adminSettings() async -> Result<SelectPlatformSettings, SelectAPIError> {
        await send(Request(.adminSettings))
    }
    
    func adminUpdateSettings(_ settings: SelectPlatformSettings) async -> Result<SelectPlatformSettings, SelectAPIError> {
        await send(Request(.adminUpdateSettings, body: settings))
    }
    
    func adminCities() async -> Result<[SelectAdminCity], SelectAPIError> {
        await send(Request(.adminCities)).map { (response: SelectAdminCitiesResponse) in response.cities }
    }
    
    func adminCreateCity(id: String, name: String, visible: Bool) async -> Result<SelectAdminCity, SelectAPIError> {
        await send(Request(.adminCreateCity, body: CityFields(id: id, name: name, visible: visible)))
    }
    
    func adminUpdateCity(id: String, name: String?, visible: Bool?) async -> Result<SelectAdminCity, SelectAPIError> {
        await send(Request(.adminUpdateCity, path: ["cityId": id], body: CityFields(name: name, visible: visible)))
    }
    
    func adminAssignGroupAdmin(groupID: String, userID: String) async -> Result<Void, SelectAPIError> {
        await sendWithoutContent(Request(.adminAssignGroupAdmin, path: ["groupId": groupID], body: ["userId": userID]))
    }
    
    func adminRemoveGroupMember(groupID: String, userID: String, reason: String) async -> Result<Void, SelectAPIError> {
        await sendWithoutContent(Request(.adminRemoveGroupMember, path: ["groupId": groupID, "userId": userID], body: ["reason": reason]))
    }
    
    func adminShutdownRoom(roomID: String, reason: String) async -> Result<Void, SelectAPIError> {
        await sendWithoutContent(Request(.adminShutdownRoom, path: ["roomId": roomID], body: ["reason": reason]))
    }
    
    // MARK: - Sending
    
    @concurrent private func send<Response: Decodable & Sendable>(_ request: Request) async -> Result<Response, SelectAPIError> {
        await perform(request).flatMap { data, _ in
            do {
                return try .success(SelectAPICoding.makeDecoder().decode(Response.self, from: data))
            } catch {
                MXLog.error("Select \(request.operation.rawValue): undecodable response: \(error)")
                return .failure(.invalidResponse)
            }
        }
    }
    
    private func sendWithoutContent(_ request: Request) async -> Result<Void, SelectAPIError> {
        await perform(request).map { _ in }
    }
    
    /// Sends the request and returns the body of a 2xx response; other statuses become `.server` errors.
    @concurrent private func perform(_ request: Request) async -> Result<(data: Data, response: HTTPURLResponse), SelectAPIError> {
        let token = request.operation.requiresAuthentication ? accessToken() : nil
        if request.operation.requiresAuthentication, token == nil {
            return .failure(.notAuthenticated)
        }
        let baseURL: URL
        switch await serviceDiscovery.backendBaseURL() {
        case .success(let url): baseURL = url
        case .failure(let error): return .failure(error)
        }
        guard var urlRequest = request.urlRequest(baseURL: baseURL) else {
            MXLog.error("Select \(request.operation.rawValue): invalid request URL")
            return .failure(.invalidResponse)
        }
        if let token {
            urlRequest.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await transport.response(for: urlRequest)
        } catch {
            // Not the error itself: a URLError carries the URL, and with it a search query.
            MXLog.error("Select \(request.operation.rawValue) failed: \((error as? URLError)?.code.rawValue ?? 0)")
            return .failure(.network)
        }
        guard let httpResponse = response as? HTTPURLResponse else { return .failure(.invalidResponse) }
        guard (200..<300).contains(httpResponse.statusCode) else {
            MXLog.info("Select \(request.operation.rawValue) answered \(httpResponse.statusCode)")
            guard let serverError = SelectAPIServerError(status: httpResponse.statusCode,
                                                         body: data,
                                                         retryAfterHeader: httpResponse.value(forHTTPHeaderField: "Retry-After")) else {
                // A gateway page instead of the backend: the server is down, not off-contract.
                return .failure(httpResponse.statusCode >= 500 ? .serverUnavailable : .invalidResponse)
            }
            return .failure(.server(serverError))
        }
        return .success((data, httpResponse))
    }
}

// MARK: - Request

/// One call of a contract operation before the base URL and the token are known.
private nonisolated struct Request {
    let operation: SelectAPIOperation
    let path: [String: String]
    let query: [String: String?]
    /// Encodes the body when the request is sent, off the main actor.
    let makeBody: @Sendable () throws -> Data?
    let contentType: String?
    let headers: [String: String]
    
    init(_ operation: SelectAPIOperation,
         path: [String: String] = [:],
         query: [String: String?] = [:],
         body: some Encodable & Sendable,
         headers: [String: String] = [:]) {
        self.operation = operation
        self.path = path
        self.query = query
        makeBody = { try SelectAPICoding.makeEncoder().encode(body) }
        contentType = "application/json"
        self.headers = headers
    }
    
    init(_ operation: SelectAPIOperation,
         path: [String: String] = [:],
         query: [String: String?] = [:],
         body: Data? = nil,
         contentType: String? = nil,
         headers: [String: String] = [:]) {
        self.operation = operation
        self.path = path
        self.query = query
        makeBody = { body }
        self.contentType = contentType
        self.headers = headers
    }
    
    /// Path parameters and query values are percent-encoded whole (`@user:server` → `%40user%3Aserver`);
    /// commas stay, being the list separator of `style: form, explode: false`.
    func urlRequest(baseURL: URL) -> URLRequest? {
        var path = operation.pathTemplate
        for (name, value) in self.path {
            path = path.replacingOccurrences(of: "{\(name)}", with: Self.percentEncoded(value))
        }
        guard !path.contains("{"), var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false) else { return nil }
        components.percentEncodedPath = components.percentEncodedPath.trimmingSuffix("/") + path
        let queryItems = query.compactMap { name, value in value.map { "\(name)=\(Self.percentEncoded($0))" } }.sorted()
        components.percentEncodedQuery = queryItems.isEmpty ? nil : queryItems.joined(separator: "&")
        guard let url = components.url else { return nil }
        
        var request = URLRequest(url: url)
        request.httpMethod = operation.method
        do {
            request.httpBody = try makeBody()
        } catch {
            // Unreachable for the contract types (no floats); logged so a new type that can fail shows up.
            MXLog.error("Failed encoding the Select \(operation.rawValue) body: \(error)")
        }
        // The complaint attachment is a file, everything else JSON.
        request.setValue(operation == .adminComplaintAttachment ? "*/*" : "application/json", forHTTPHeaderField: "Accept")
        if let contentType {
            request.setValue(contentType, forHTTPHeaderField: "Content-Type")
        }
        for (name, value) in headers {
            request.setValue(value, forHTTPHeaderField: name)
        }
        return request
    }
    
    private static let allowedCharacters = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~,")
    
    private static func percentEncoded(_ value: String) -> String {
        value.addingPercentEncoding(withAllowedCharacters: allowedCharacters) ?? value
    }
}

private nonisolated extension String {
    func trimmingSuffix(_ suffix: String) -> String {
        hasSuffix(suffix) ? String(dropLast(suffix.count)) : self
    }
}

// MARK: - Request bodies

private nonisolated struct CodeSubmission: Encodable {
    let requestID: String
    let code: String
}

private nonisolated struct ContactHashes: Encodable {
    let pepperVersion: Int
    let hashes: [String]
}

private nonisolated struct ComplaintUpdate: Encodable {
    let status: SelectComplaintStatus
    let resolution: String?
}

private nonisolated struct CityFields: Encodable {
    var id: String?
    let name: String?
    let visible: Bool?
}

/// `multipart/form-data` for `createComplaint`: the complaint as a JSON part, then the files as `attachments`.
private nonisolated struct MultipartBody {
    let data: Data
    let contentType: String
    
    init(complaint: SelectComplaintRequest, attachments: [SelectComplaintAttachmentUpload], boundary: String = "select-\(UUID().uuidString)") throws {
        var data = Data()
        func append(_ string: String) {
            data.append(Data(string.utf8))
        }
        
        append("--\(boundary)\r\n")
        append("Content-Disposition: form-data; name=\"complaint\"\r\n")
        append("Content-Type: application/json\r\n\r\n")
        try data.append(SelectAPICoding.makeEncoder().encode(complaint))
        append("\r\n")
        for attachment in attachments {
            let fileName = attachment.fileName.filter { !"\"\r\n".contains($0) }
            append("--\(boundary)\r\n")
            append("Content-Disposition: form-data; name=\"attachments\"; filename=\"\(fileName)\"\r\n")
            append("Content-Type: \(attachment.contentType.rawValue)\r\n\r\n")
            data.append(attachment.data)
            append("\r\n")
        }
        append("--\(boundary)--\r\n")
        
        self.data = data
        contentType = "multipart/form-data; boundary=\(boundary)"
    }
}
