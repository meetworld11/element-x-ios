//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import ArgumentParser
import Foundation
import SelectToolsKit

@main
struct CheckUpstreamEdits: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "check-upstream-edits",
                                                    abstract: "Checks that every committed upstream edit is in Select/upstream-exceptions.yml and within its budget.")
    
    @Option(help: "The upstream ref to compare with (through the merge base).")
    var base = "upstream/develop"
    
    @Option(help: "The registry, relative to the repository root.")
    var registry = "Select/upstream-exceptions.yml"
    
    @Flag(help: "Check the staged result of an uncommitted merge of --base instead of the commits (sync-upstream.sh).")
    var index = false
    
    func run() throws {
        let git = try Git.currentRepository()
        let exceptions = try UpstreamExceptions.load(from: git.repository.appending(path: registry))
        let report = try UpstreamEditsChecker(git: git, registry: exceptions).check(base: base, inIndex: index)
        
        for usage in report.usage {
            print("  \(usage.path): \(usage.changedLines)/\(usage.budget)")
        }
        for path in report.addedFiles {
            print("  \(path): added")
        }
        print("Upstream-правки: \(report.usage.count) изменённых файлов, \(report.changedLines) строк (бюджет \(report.totalBudget), лимит \(report.totalBudgetLimit)); added-файлов: \(report.addedFiles.count)")
        
        for path in report.staleEntries {
            print("⚠️ \(path): в реестре, но не изменён — уберите запись")
        }
        
        guard report.violations.isEmpty else {
            for violation in report.violations {
                print("✗ \(violation)")
            }
            throw ExitCode.failure
        }
        print("✓ check-upstream-edits")
    }
}
