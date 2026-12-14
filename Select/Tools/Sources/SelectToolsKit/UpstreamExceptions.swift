//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Yams

/// The registry of upstream files the fork is allowed to touch: `Select/upstream-exceptions.yml`.
public struct UpstreamExceptions: Decodable, Sendable {
    /// An existing upstream file with a small, budgeted edit (a hook call).
    public struct Modified: Decodable, Sendable {
        public let path: String
        public let reason: String
        /// Added + deleted lines as counted by `git diff --numstat`.
        public let maxChangedLines: Int
        /// Lines that may appear inside a merge conflict in this file.
        public let hookLines: [String]
        
        enum CodingKeys: String, CodingKey {
            case path, reason
            case maxChangedLines = "max_changed_lines"
            case hookLines = "hook_lines"
        }
        
        public init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            path = try container.decode(String.self, forKey: .path)
            reason = try container.decode(String.self, forKey: .reason)
            maxChangedLines = try container.decode(Int.self, forKey: .maxChangedLines)
            hookLines = try container.decodeIfPresent([String].self, forKey: .hookLines) ?? []
        }
    }
    
    /// A new upstream-style file (a hook) that doesn't exist upstream.
    public struct Added: Decodable, Sendable {
        public let path: String
        public let reason: String
    }
    
    /// The cap on the sum of all `max_changed_lines` (AC-F2); raising it needs its own PR.
    public let totalBudgetLimit: Int
    public let modified: [Modified]
    public let added: [Added]
    
    enum CodingKeys: String, CodingKey {
        case totalBudgetLimit = "total_budget_limit"
        case modified, added
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        totalBudgetLimit = try container.decode(Int.self, forKey: .totalBudgetLimit)
        modified = try container.decodeIfPresent([Modified].self, forKey: .modified) ?? []
        added = try container.decodeIfPresent([Added].self, forKey: .added) ?? []
    }
    
    public static func load(from url: URL) throws -> UpstreamExceptions {
        try YAMLDecoder().decode(UpstreamExceptions.self, from: String(contentsOf: url, encoding: .utf8))
    }
    
    public var totalBudget: Int {
        modified.reduce(0) { $0 + $1.maxChangedLines }
    }
    
    public func modifiedEntry(for path: String) -> Modified? {
        modified.first { $0.path == path }
    }
    
    public func isAdded(_ path: String) -> Bool {
        added.contains { $0.path == path }
    }
}
