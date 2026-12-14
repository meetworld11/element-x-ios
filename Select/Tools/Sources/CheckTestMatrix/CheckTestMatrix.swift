//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import ArgumentParser
import Foundation
import SelectToolsKit

@main
struct CheckTestMatrix: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "check-test-matrix",
                                                    abstract: "Checks Select/Tests/test-matrix.yml against the tests in the code (AC-T4).")
    
    @Flag(help: "Check every required scenario and the replaced view count (test.sh all).")
    var strict = false
    
    func run() throws {
        let git = try Git.currentRepository()
        let problems = try TestMatrixChecker(root: git.repository).check(strict: strict)
        guard problems.isEmpty else {
            problems.forEach { print("✗ \($0)") }
            throw ExitCode.failure
        }
        print("✓ check-test-matrix\(strict ? " --strict" : "")")
    }
}
