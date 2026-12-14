//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// The operations and examples of the backend contract, generated from `Select/Docs/backend-api.yaml`
/// into `Select/Generated/App/SelectContractExamples.swift` by `generate-contract-examples`.
///
/// The contract tests check the client against them and `SelectAPIClientMock` scenarios answer with them.
nonisolated enum SelectContract {
    struct Operation: Sendable {
        let id: String
        let method: String
        let path: String
        let isAuthenticated: Bool
        let queryParameters: [String]
        let requestExamples: [Example]
        let responses: [Response]
    }
    
    struct Response: Sendable {
        let status: Int
        let examples: [Example]
    }
    
    struct Example: Sendable {
        let name: String
        let json: String
    }
    
    static func operation(_ operation: SelectAPIOperation) -> Operation {
        guard let match = operations.first(where: { $0.id == operation.rawValue }) else {
            fatalError("\(operation.rawValue) isn't in the contract")
        }
        return match
    }
    
    /// The example `name` of the response with `status`.
    static func example(_ operation: SelectAPIOperation, status: Int, name: String = "default") -> Data {
        guard let example = self.operation(operation).responses.first(where: { $0.status == status })?.examples.first(where: { $0.name == name }) else {
            fatalError("\(operation.rawValue) has no \(status) example \(name)")
        }
        return Data(example.json.utf8)
    }
    
    /// A response example decoded as the client decodes it.
    static func response<Response: Decodable>(_ type: Response.Type = Response.self,
                                              of operation: SelectAPIOperation,
                                              status: Int = 200,
                                              example name: String = "default") -> Response {
        do {
            return try SelectAPICoding.makeDecoder().decode(type, from: example(operation, status: status, name: name))
        } catch {
            fatalError("\(operation.rawValue) \(status) \(name) doesn't decode: \(error)")
        }
    }
    
    /// An error example as the client returns it.
    static func error(of operation: SelectAPIOperation, status: Int, example name: String) -> SelectAPIError {
        guard let error = SelectAPIServerError(status: status, body: example(operation, status: status, name: name), retryAfterHeader: nil) else {
            fatalError("\(operation.rawValue) \(status) \(name) isn't a contract error")
        }
        return .server(error)
    }
}
