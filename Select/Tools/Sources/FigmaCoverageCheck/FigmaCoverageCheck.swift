//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import ArgumentParser
import Foundation
import SelectToolsKit

@main
struct FigmaCoverageCheck: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "figma-coverage-check",
                                                    abstract: "Checks Select/Docs/figma-coverage.md against the previews in the code (AC-C1).")
    
    @Flag(help: "Every frame has to be done or obsolete (test.sh all).")
    var strict = false
    
    func run() throws {
        let git = try Git.currentRepository()
        let problems = try FigmaCoverageChecker(root: git.repository).check(strict: strict)
        guard problems.isEmpty else {
            problems.forEach { print("✗ \($0)") }
            throw ExitCode.failure
        }
        print("✓ figma-coverage-check\(strict ? " --strict" : "")")
    }
}
