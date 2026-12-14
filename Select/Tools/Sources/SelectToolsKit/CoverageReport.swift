//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Yams

/// Unit test coverage of Select code (AC-T3), computed from `xcrun xccov view --report --json`.
public struct CoverageReport {
    public struct Configuration: Decodable, Sendable {
        public let enforce: Bool
        public let threshold: Double
    }
    
    public struct File: Equatable {
        public let path: String
        public let coveredLines: Int
        public let executableLines: Int
    }
    
    public let files: [File]
    
    public var coveredLines: Int {
        files.reduce(0) { $0 + $1.coveredLines }
    }
    
    public var executableLines: Int {
        files.reduce(0) { $0 + $1.executableLines }
    }
    
    /// 1 when there is nothing to cover yet.
    public var ratio: Double {
        executableLines == 0 ? 1 : Double(coveredLines) / Double(executableLines)
    }
    
    /// Keeps the files of `Select/Sources/**` except `*/View/*` and `*/Testing/*`; `Select/Generated/**` is outside `Sources`.
    public init(xccovJSON: Data) throws {
        struct Report: Decodable {
            struct Target: Decodable {
                let files: [Entry]
            }
            
            struct Entry: Decodable {
                let path: String
                let coveredLines: Int
                let executableLines: Int
            }
            
            let targets: [Target]
        }
        
        let report = try JSONDecoder().decode(Report.self, from: xccovJSON)
        var seen = Set<String>()
        files = report.targets.flatMap(\.files)
            .filter { entry in
                entry.path.contains("/Select/Sources/") && !entry.path.contains("/View/") && !entry.path.contains("/Testing/")
            }
            .filter { seen.insert($0.path).inserted }
            .map { File(path: $0.path, coveredLines: $0.coveredLines, executableLines: $0.executableLines) }
    }
    
    public static func loadConfiguration(from url: URL) throws -> Configuration {
        try YAMLDecoder().decode(Configuration.self, from: String(contentsOf: url, encoding: .utf8))
    }
}
