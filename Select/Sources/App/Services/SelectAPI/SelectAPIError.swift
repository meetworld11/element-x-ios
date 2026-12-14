//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// Why a Select backend request failed.
nonisolated enum SelectAPIError: Error, Equatable, Sendable {
    /// The backend address couldn't be found (`.well-known`) or a gateway answered 5xx: the server is unavailable.
    case serverUnavailable
    /// The request didn't complete: no connection or a timeout.
    case network
    /// An operation that needs the Matrix access token was called without a session.
    case notAuthenticated
    /// The backend refused the request with a contract error.
    case server(SelectAPIServerError)
    /// The response doesn't follow the contract.
    case invalidResponse
}

/// The contract `Error` body with its HTTP status.
nonisolated struct SelectAPIServerError: Equatable, Sendable {
    let status: Int
    let code: SelectAPIErrorCode
    /// The request field the error refers to, e.g. `nick` for `NICK_TAKEN`.
    var field: String?
    /// For `RATE_LIMITED`: seconds before a retry, from the body or the `Retry-After` header.
    var retryAfter: Int?
    
    /// Decodes an error response; `nil` when the body isn't a contract error.
    init?(status: Int, body: Data, retryAfterHeader: String?) {
        struct Body: Decodable {
            let code: String
            let field: String?
            let retryAfter: Int?
        }
        
        guard let decoded = try? SelectAPICoding.makeDecoder().decode(Body.self, from: body) else { return nil }
        self.init(status: status,
                  code: SelectAPIErrorCode(rawValue: decoded.code),
                  field: decoded.field,
                  retryAfter: decoded.retryAfter ?? retryAfterHeader.flatMap { Int($0) })
    }
    
    init(status: Int, code: SelectAPIErrorCode, field: String? = nil, retryAfter: Int? = nil) {
        self.status = status
        self.code = code
        self.field = field
        self.retryAfter = retryAfter
    }
}

/// The machine code of a contract error; a code the client doesn't know shows as a generic error.
nonisolated enum SelectAPIErrorCode: Equatable, Sendable {
    case validationFailed
    case unauthorized
    case forbidden
    case notFound
    case rateLimited
    case invalidCode
    case codeExpired
    case accountBlocked
    case underage
    case consentRequired
    case unknownCity
    case nickTaken
    case reauthRequired
    case pepperOutdated
    case conflict
    case unknown(String)
    
    private static let known: [String: SelectAPIErrorCode] = ["VALIDATION_FAILED": .validationFailed,
                                                              "UNAUTHORIZED": .unauthorized,
                                                              "FORBIDDEN": .forbidden,
                                                              "NOT_FOUND": .notFound,
                                                              "RATE_LIMITED": .rateLimited,
                                                              "INVALID_CODE": .invalidCode,
                                                              "CODE_EXPIRED": .codeExpired,
                                                              "ACCOUNT_BLOCKED": .accountBlocked,
                                                              "UNDERAGE": .underage,
                                                              "CONSENT_REQUIRED": .consentRequired,
                                                              "UNKNOWN_CITY": .unknownCity,
                                                              "NICK_TAKEN": .nickTaken,
                                                              "REAUTH_REQUIRED": .reauthRequired,
                                                              "PEPPER_OUTDATED": .pepperOutdated,
                                                              "CONFLICT": .conflict]
    
    init(rawValue: String) {
        self = Self.known[rawValue] ?? .unknown(rawValue)
    }
    
    var rawValue: String {
        if case .unknown(let code) = self {
            return code
        }
        return Self.known.first { $0.value == self }?.key ?? ""
    }
}
