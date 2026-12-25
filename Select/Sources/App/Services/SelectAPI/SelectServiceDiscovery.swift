//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Synchronization

// sourcery: AutoMockable
/// Sends HTTP requests; `URLSession` in the app, a mock in tests.
nonisolated protocol SelectHTTPTransportProtocol: Sendable {
    func response(for request: URLRequest) async throws -> (Data, URLResponse)
}

nonisolated extension URLSession: SelectHTTPTransportProtocol {
    func response(for request: URLRequest) async throws -> (Data, URLResponse) {
        try await data(for: request)
    }
}

// sourcery: AutoMockable
/// Finds the backend base URL before there is a Matrix session (sign-in runs without a `Client`).
nonisolated protocol SelectServiceDiscoveryProtocol: Sendable {
    /// The backend base URL from `io.select.api.base_url`; `.serverUnavailable` when it can't be found.
    func backendBaseURL() async -> Result<URL, SelectAPIError>
}

/// Reads `https://<server name>/.well-known/matrix/client` and keeps the backend URL for the life of the app.
///
/// The SDK only exposes `element.json` from `.well-known`, so the file is fetched here directly.
final nonisolated class SelectServiceDiscovery: SelectServiceDiscoveryProtocol {
    private let serverName: String
    private let transport: SelectHTTPTransportProtocol
    /// The request in flight or the one that succeeded, shared by every caller.
    private let lookup = Mutex<Task<Result<URL, SelectAPIError>, Never>?>(nil)
    
    init(serverName: String, transport: SelectHTTPTransportProtocol = URLSession.shared) {
        self.serverName = serverName
        self.transport = transport
    }
    
    func backendBaseURL() async -> Result<URL, SelectAPIError> {
        let task = lookup.withLock { lookup in
            if let lookup {
                return lookup
            }
            let task = Task { await requestBaseURL() }
            lookup = task
            return task
        }
        let result = await task.value
        if case .failure = result {
            // The next call asks again, unless another caller already does.
            lookup.withLock { lookup in
                if lookup == task {
                    lookup = nil
                }
            }
        }
        return result
    }
    
    private func requestBaseURL() async -> Result<URL, SelectAPIError> {
        guard let wellKnownURL = URL(string: "https://\(serverName)/.well-known/matrix/client", encodingInvalidCharacters: false) else {
            MXLog.error("Invalid Select server name")
            return .failure(.serverUnavailable)
        }
        
        do {
            let (data, response) = try await transport.response(for: URLRequest(url: wellKnownURL))
            guard (response as? HTTPURLResponse)?.statusCode == 200 else {
                MXLog.error("Select .well-known answered \((response as? HTTPURLResponse)?.statusCode ?? 0)")
                return .failure(.serverUnavailable)
            }
            let wellKnown = try JSONDecoder().decode(WellKnown.self, from: data)
            guard let url = URL(string: wellKnown.api.baseURL), url.scheme == "https" || url.scheme == "http" else {
                MXLog.error("Select .well-known has an invalid backend URL")
                return .failure(.serverUnavailable)
            }
            return .success(url)
        } catch {
            MXLog.error("Select .well-known failed: \(error)")
            return .failure(.serverUnavailable)
        }
    }
    
    private struct WellKnown: Decodable {
        struct API: Decodable {
            let baseURL: String
            
            enum CodingKeys: String, CodingKey {
                case baseURL = "base_url"
            }
        }
        
        let api: API
        
        enum CodingKeys: String, CodingKey {
            case api = "io.select.api"
        }
    }
}
