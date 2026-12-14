//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// Checks an in-progress merge: every conflict hunk must sit on one of the registry's `hook_lines` (AC-F3).
public struct ConflictChecker {
    public enum Violation: Equatable, CustomStringConvertible {
        case notInRegistry(path: String)
        case hunkWithoutHookLine(path: String, line: Int)
        
        public var description: String {
            switch self {
            case .notInRegistry(let path):
                "\(path): конфликт в файле, которого нет в реестре"
            case .hunkWithoutHookLine(let path, let line):
                "\(path):\(line): конфликт не затрагивает строку хука из hook_lines"
            }
        }
    }
    
    private let git: Git
    private let registry: UpstreamExceptions
    
    public init(git: Git, registry: UpstreamExceptions) {
        self.git = git
        self.registry = registry
    }
    
    public func conflictedPaths() throws -> [String] {
        try git.run(["diff", "--name-only", "--diff-filter=U"]).split(separator: "\n").map(String.init)
    }
    
    public func check() throws -> [Violation] {
        try conflictedPaths().flatMap { path -> [Violation] in
            guard let entry = registry.modifiedEntry(for: path) else {
                return [.notInRegistry(path: path)]
            }
            let content = try String(contentsOf: git.repository.appending(path: path), encoding: .utf8)
            return Self.hunks(in: content)
                .filter { hunk in !hunk.lines.contains { line in entry.hookLines.contains { line.contains($0) } } }
                .map { .hunkWithoutHookLine(path: path, line: $0.startLine) }
        }
    }
    
    // MARK: - Private
    
    private struct Hunk {
        let startLine: Int
        var lines: [String] = []
    }
    
    /// Conflict hunks between `<<<<<<<` and `>>>>>>>`, without the marker lines.
    private static func hunks(in content: String) -> [Hunk] {
        var hunks: [Hunk] = []
        var current: Hunk?
        
        for (index, line) in content.components(separatedBy: "\n").enumerated() {
            if line.hasPrefix("<<<<<<<") {
                current = Hunk(startLine: index + 1)
            } else if line.hasPrefix(">>>>>>>") {
                if let hunk = current {
                    hunks.append(hunk)
                }
                current = nil
            } else if line.hasPrefix("=======") || line.hasPrefix("|||||||") {
                continue
            } else {
                current?.lines.append(line)
            }
        }
        return hunks
    }
}
