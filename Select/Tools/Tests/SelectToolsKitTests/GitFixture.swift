//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
@testable import SelectToolsKit

/// A throwaway git repository: an `upstream` branch with the upstream files and a `main` branch for the fork.
final class GitFixture {
    let directory: URL
    let git: Git
    
    init(upstreamFiles: [String: String]) throws {
        directory = FileManager.default.temporaryDirectory.appending(path: "select-tools-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        git = Git(repository: directory)
        
        try git.run(["init", "--quiet", "--initial-branch", "upstream"])
        try git.run(["config", "user.name", "Fixture"])
        try git.run(["config", "user.email", "fixture@example.com"])
        try git.run(["config", "commit.gpgsign", "false"])
        try commit(upstreamFiles, message: "Upstream")
        try git.run(["switch", "--quiet", "-c", "main"])
    }
    
    deinit {
        try? FileManager.default.removeItem(at: directory)
    }
    
    func commit(_ files: [String: String], message: String) throws {
        for (path, content) in files {
            let url = directory.appending(path: path)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try content.write(to: url, atomically: true, encoding: .utf8)
        }
        try git.run(["add", "--all"])
        try git.run(["commit", "--quiet", "--allow-empty", "-m", message])
    }
    
    func read(_ path: String) throws -> String {
        try String(contentsOf: directory.appending(path: path), encoding: .utf8)
    }
    
    func write(_ content: String, to path: String) throws {
        let url = directory.appending(path: path)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try content.write(to: url, atomically: true, encoding: .utf8)
    }
}

/// Lines `first…last` joined with newlines, so fixtures can change exactly one line.
func lines(_ range: ClosedRange<Int>, replacing replacements: [Int: String] = [:]) -> String {
    range.map { replacements[$0] ?? "line \($0)" }.joined(separator: "\n") + "\n"
}
