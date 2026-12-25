//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Foundation
import Testing

struct SelectAPIClientTests {
    @Test("An authenticated operation sends the access token")
    func authenticatedOperation() async {
        let transport = SelectHTTPTransportMock.answering(status: 200, body: SelectContract.example(.dmPolicy, status: 200))
        
        let result = await makeClient(transport: transport) { "syt_token" }.dmPolicy()
        
        #expect(result == .success(.everyone))
        #expect(transport.responseForReceivedRequest?.value(forHTTPHeaderField: "Authorization") == "Bearer syt_token")
    }
    
    @Test("Signing in neither reads nor sends the access token")
    func signIn() async {
        let transport = SelectHTTPTransportMock.answering(status: 202, body: SelectContract.example(.requestOTP, status: 202))
        let client = makeClient(transport: transport) {
            Issue.record("The access token was read")
            return "syt_token"
        }
        
        let result = await client.requestOTP(phone: "+447700900123")
        
        #expect(result == .success(SelectOTPChallenge(requestID: "5b0f8a52-1f3e-4a8e-9a39-2a7c3c1d9e10", resendAfter: 60)))
        #expect(transport.responseForReceivedRequest?.value(forHTTPHeaderField: "Authorization") == nil)
    }
    
    @Test("The access token is read off the main thread")
    func accessTokenThread() async {
        let transport = SelectHTTPTransportMock.answering(status: 200, body: SelectContract.example(.dmPolicy, status: 200))
        let client = makeClient(transport: transport) { Thread.isMainThread ? nil : "syt_token" }
        
        #expect(await client.dmPolicy() == .success(.everyone))
    }
    
    @Test("Without a session an authenticated operation fails before sending")
    func authenticatedOperationWithoutSession() async {
        let transport = SelectHTTPTransportMock.answering(status: 200, body: Data())
        
        let result = await makeClient(transport: transport) { nil }.myCities()
        
        #expect(result == .failure(.notAuthenticated))
        #expect(!transport.responseForCalled)
    }
    
    @Test("Without the backend address the server is unavailable")
    func unknownBackendAddress() async {
        let transport = SelectHTTPTransportMock.answering(status: 200, body: Data())
        let serviceDiscovery = SelectServiceDiscoveryMock()
        serviceDiscovery.backendBaseURLReturnValue = .failure(.serverUnavailable)
        let client = SelectAPIClient(serviceDiscovery: serviceDiscovery, transport: transport) { nil }
        
        #expect(await client.cities() == .failure(.serverUnavailable))
        #expect(!transport.responseForCalled)
    }
    
    @Test("A transport failure is a network error")
    func transportFailure() async {
        let transport = SelectHTTPTransportMock()
        transport.responseForThrowableError = URLError(.notConnectedToInternet)
        
        #expect(await makeClient(transport: transport).cities() == .failure(.network))
    }
    
    @Test("A rate limit takes the `Retry-After` header when the body has none")
    func rateLimit() async {
        let body = Data(#"{"code":"RATE_LIMITED","message":"Too many requests"}"#.utf8)
        let transport = SelectHTTPTransportMock.answering(status: 429, body: body, headers: ["Retry-After": "30"])
        
        let result = await makeClient(transport: transport).requestOTP(phone: "+447700900123")
        
        #expect(result == .failure(.server(SelectAPIServerError(status: 429, code: .rateLimited, retryAfter: 30))))
    }
    
    @Test("An unknown error code is kept")
    func unknownErrorCode() async {
        let body = Data(#"{"code":"SOMETHING_NEW","message":"New","field":"nick"}"#.utf8)
        let transport = SelectHTTPTransportMock.answering(status: 400, body: body)
        
        let result = await makeClient(transport: transport).updateMyProfile(SelectProfileUpdate(nick: "anna"))
        
        #expect(result == .failure(.server(SelectAPIServerError(status: 400, code: .unknown("SOMETHING_NEW"), field: "nick"))))
    }
    
    @Test("A gateway error page means the server is unavailable")
    func gatewayError() async {
        let transport = SelectHTTPTransportMock.answering(status: 502, body: Data("<html>Bad gateway</html>".utf8))
        
        #expect(await makeClient(transport: transport).cities() == .failure(.serverUnavailable))
    }
    
    @Test("Responses outside the contract are invalid")
    func responsesOutsideTheContract() async {
        let notJSON = SelectHTTPTransportMock.answering(status: 404, body: Data("<html>Not found</html>".utf8))
        let wrongShape = SelectHTTPTransportMock.answering(status: 200, body: Data("{}".utf8))
        let notHTTP = SelectHTTPTransportMock()
        notHTTP.responseForReturnValue = (Data(), URLResponse())
        
        #expect(await makeClient(transport: notJSON).cities() == .failure(.invalidResponse))
        #expect(await makeClient(transport: wrongShape).cities() == .failure(.invalidResponse))
        #expect(await makeClient(transport: notHTTP).cities() == .failure(.invalidResponse))
    }
    
    @Test("Path parameters are percent-encoded under the base path")
    func pathParameters() async throws {
        let transport = SelectHTTPTransportMock.answering(status: 200, body: SelectContract.example(.profile, status: 200))
        
        _ = await makeClient(transport: transport, baseURL: "https://select.example/api/").profile(userID: "@anna:select.test")
        
        let url = try #require(transport.responseForReceivedRequest?.url)
        #expect(url.absoluteString == "https://select.example/api/users/%40anna%3Aselect.test/profile")
    }
    
    @Test("The query leaves out missing parameters and joins lists")
    func query() async {
        let groups = SelectHTTPTransportMock.answering(status: 200, body: SelectContract.example(.groups, status: 200))
        let roles = SelectHTTPTransportMock.answering(status: 200, body: SelectContract.example(.roles, status: 200))
        
        _ = await makeClient(transport: groups).groups(cityID: "moscow", query: "a+b c", cursor: nil, limit: 30)
        _ = await makeClient(transport: roles).roles(userIDs: ["@a:select.test", "@b:select.test"])
        
        #expect(groups.responseForReceivedRequest?.url?.query(percentEncoded: true) == "city=moscow&limit=30&q=a%2Bb%20c")
        #expect(roles.responseForReceivedRequest?.url?.query(percentEncoded: true) == "user_ids=%40a%3Aselect.test,%40b%3Aselect.test")
    }
    
    @Test("Deleting the account sends the reauth code")
    func deleteAccount() async {
        let transport = SelectHTTPTransportMock.answering(status: 204, body: Data())
        
        let result = await makeClient(transport: transport).deleteMe(reauthCode: "ra_code")
        
        #expect((try? result.get()) != nil)
        #expect(transport.responseForReceivedRequest?.httpMethod == "DELETE")
        #expect(transport.responseForReceivedRequest?.value(forHTTPHeaderField: "X-Reauth-Code") == "ra_code")
    }
    
    @Test("A complaint is multipart with the JSON and the files")
    func complaint() async throws {
        let transport = SelectHTTPTransportMock.answering(status: 201, body: SelectContract.example(.createComplaint, status: 201))
        let complaint = SelectComplaintRequest(targetUserID: "@max:select.test", reason: "spam", comment: "Комментарий")
        let attachment = SelectComplaintAttachmentUpload(data: Data("PNGDATA".utf8), contentType: .png, fileName: "scr\r\neen\".png")
        
        let result = await makeClient(transport: transport).createComplaint(complaint, attachments: [attachment])
        
        #expect(result == .success("9a8b7c6d-5e4f-4a3b-8c2d-1e0f9a8b7c6d"))
        let request = try #require(transport.responseForReceivedRequest)
        let contentType = try #require(request.value(forHTTPHeaderField: "Content-Type"))
        let boundary = try #require(contentType.split(separator: "boundary=").last.map(String.init))
        let body = try String(decoding: #require(request.httpBody), as: UTF8.self)
        #expect(contentType.hasPrefix("multipart/form-data; boundary="))
        #expect(body.contains("--\(boundary)\r\nContent-Disposition: form-data; name=\"complaint\"\r\nContent-Type: application/json\r\n\r\n"))
        #expect(body.contains(#"{"comment":"Комментарий","reason":"spam","targetUserId":"@max:select.test"}"#))
        #expect(body.contains("Content-Disposition: form-data; name=\"attachments\"; filename=\"screen.png\"\r\nContent-Type: image/png\r\n\r\nPNGDATA\r\n"))
        #expect(body.hasSuffix("--\(boundary)--\r\n"))
    }
    
    @Test("An attachment is returned as it is")
    func attachment() async {
        let transport = SelectHTTPTransportMock.answering(status: 200, body: Data([0xFF, 0xD8]))
        
        let result = await makeClient(transport: transport).adminComplaintAttachment(complaintID: "c", attachmentID: "a")
        
        #expect(result == .success(Data([0xFF, 0xD8])))
        #expect(transport.responseForReceivedRequest?.value(forHTTPHeaderField: "Accept") == "*/*")
    }
    
    // MARK: - Helpers
    
    private func makeClient(transport: SelectHTTPTransportMock,
                            baseURL: String = "https://api.select.test",
                            accessToken: @escaping @Sendable () -> String? = { "token" }) -> SelectAPIClient {
        let serviceDiscovery = SelectServiceDiscoveryMock()
        serviceDiscovery.backendBaseURLReturnValue = .success(URL(string: baseURL)!)
        return SelectAPIClient(serviceDiscovery: serviceDiscovery, transport: transport, accessToken: accessToken)
    }
}
