//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import ArgumentParser
import Foundation
import SelectToolsKit

@main
struct ConflictCheck: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "conflict-check",
                                                    abstract: "Fails when a merge conflict is outside the registry's hook lines.")
    
    @Option(help: "The registry, relative to the repository root.")
    var registry = "Select/upstream-exceptions.yml"
    
    func run() throws {
        let git = try Git.currentRepository()
        let exceptions = try UpstreamExceptions.load(from: git.repository.appending(path: registry))
        let checker = ConflictChecker(git: git, registry: exceptions)
        let violations = try checker.check()
        
        try print("Конфликтов: \(checker.conflictedPaths().count) файлов")
        guard violations.isEmpty else {
            violations.forEach { print("✗ \($0)") }
            throw ExitCode.failure
        }
        print("✓ conflict-check")
    }
}
