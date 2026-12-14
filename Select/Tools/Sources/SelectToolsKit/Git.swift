//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// A thin wrapper around the `git` command line, bound to one repository.
public struct Git: Sendable {
    public let repository: URL
    
    public init(repository: URL) {
        self.repository = repository
    }
    
    /// The top level of the repository that contains the current directory.
    public static func currentRepository() throws -> Git {
        let probe = Git(repository: URL(filePath: FileManager.default.currentDirectoryPath))
        let root = try probe.run(["rev-parse", "--show-toplevel"]).trimmingCharacters(in: .whitespacesAndNewlines)
        return Git(repository: URL(filePath: root))
    }
    
    /// Runs `git <arguments>` and returns standard output; throws when git exits with a non-zero status.
    @discardableResult
    public func run(_ arguments: [String]) throws -> String {
        let result = try runAllowingFailure(arguments)
        guard result.status == 0 else {
            throw GitError(arguments: arguments, status: result.status, message: result.error)
        }
        return result.output
    }
    
    public func runAllowingFailure(_ arguments: [String]) throws -> (status: Int32, output: String, error: String) {
        let process = Process()
        process.executableURL = URL(filePath: "/usr/bin/env")
        process.arguments = ["git", "-C", repository.path(percentEncoded: false)] + arguments
        
        let output = Pipe()
        let error = Pipe()
        process.standardOutput = output
        process.standardError = error
        
        try process.run()
        let outputData = output.fileHandleForReading.readDataToEndOfFile()
        let errorData = error.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        
        return (process.terminationStatus, String(decoding: outputData, as: UTF8.self), String(decoding: errorData, as: UTF8.self))
    }
    
    /// The file content at `revision`, or `nil` when the path doesn't exist there.
    public func show(_ path: String, at revision: String) throws -> String? {
        let result = try runAllowingFailure(["show", "\(revision):\(path)"])
        return result.status == 0 ? result.output : nil
    }
    
    public func mergeBase(_ first: String, _ second: String) throws -> String {
        try run(["merge-base", first, second]).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

public struct GitError: Error, CustomStringConvertible {
    public let arguments: [String]
    public let status: Int32
    public let message: String
    
    public var description: String {
        "git \(arguments.joined(separator: " ")) завершился с кодом \(status): \(message.trimmingCharacters(in: .whitespacesAndNewlines))"
    }
}
