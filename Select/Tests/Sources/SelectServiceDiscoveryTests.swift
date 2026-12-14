//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Foundation
import Testing

struct SelectServiceDiscoveryTests {
    @Test
    func backendURLComesFromWellKnownAndIsCached() async throws {
        let transport = SelectHTTPTransportMock.answering(status: 200, body: Self.wellKnown(baseURL: "https://api.select.test"))
        let discovery = SelectServiceDiscovery(serverName: "select.test", transport: transport)
        
        let first = await discovery.backendBaseURL()
        let second = await discovery.backendBaseURL()
        
        #expect(try first == .success(#require(URL(string: "https://api.select.test"))))
        #expect(second == first)
        #expect(transport.responseForCallsCount == 1)
        #expect(transport.responseForReceivedRequest?.url?.absoluteString == "https://select.test/.well-known/matrix/client")
    }
    
    @Test
    func missingBackendKeyIsServerUnavailableAndRetried() async {
        let transport = SelectHTTPTransportMock.answering(status: 200, body: Data(#"{"m.homeserver":{"base_url":"https://matrix.select.test"}}"#.utf8))
        let discovery = SelectServiceDiscovery(serverName: "select.test", transport: transport)
        
        #expect(await discovery.backendBaseURL() == .failure(.serverUnavailable))
        #expect(await discovery.backendBaseURL() == .failure(.serverUnavailable))
        #expect(transport.responseForCallsCount == 2)
    }
    
    @Test
    func unreachableServerIsServerUnavailable() async {
        let notFound = SelectHTTPTransportMock.answering(status: 404, body: Data())
        let offline = SelectHTTPTransportMock()
        offline.responseForThrowableError = URLError(.cannotFindHost)
        let badURL = SelectHTTPTransportMock.answering(status: 200, body: Self.wellKnown(baseURL: "ftp://api.select.test"))
        
        #expect(await SelectServiceDiscovery(serverName: "select.test", transport: notFound).backendBaseURL() == .failure(.serverUnavailable))
        #expect(await SelectServiceDiscovery(serverName: "select.test", transport: offline).backendBaseURL() == .failure(.serverUnavailable))
        #expect(await SelectServiceDiscovery(serverName: "select.test", transport: badURL).backendBaseURL() == .failure(.serverUnavailable))
    }
    
    @Test
    func invalidServerNameIsServerUnavailable() async {
        let transport = SelectHTTPTransportMock.answering(status: 200, body: Data())
        
        #expect(await SelectServiceDiscovery(serverName: "bad host/name", transport: transport).backendBaseURL() == .failure(.serverUnavailable))
    }
    
    // MARK: - Helpers
    
    private static func wellKnown(baseURL: String) -> Data {
        Data(#"{"m.homeserver":{"base_url":"https://matrix.select.test"},"io.select.api":{"base_url":"\#(baseURL)"}}"#.utf8)
    }
}
