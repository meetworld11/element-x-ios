//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
@testable import SelectToolsKit
import Testing
import Yams

struct UpstreamEditsCheckerTests {
    @Test
    func registeredEditsWithinBudgetPass() throws {
        let fixture = try GitFixture(upstreamFiles: ["App/Coordinator.swift": lines(1...5)])
        try fixture.commit(["App/Coordinator.swift": lines(1...5, replacing: [3: "line 3.screenOverridable()"]),
                            "App/Hooks/NewHook.swift": "protocol NewHookProtocol { }\n",
                            "Select/Anything.swift": "// ours, never counted\n"],
                           message: "Fork")
        
        let report = try check(fixture, registry: registry(budget: 2))
        
        #expect(report.violations.isEmpty)
        #expect(report.usage == [.init(path: "App/Coordinator.swift", changedLines: 2, budget: 2)])
        #expect(report.addedFiles == ["App/Hooks/NewHook.swift"])
        #expect(report.staleEntries.isEmpty)
    }
    
    @Test
    func unchangedRegistryEntriesAreReportedAsStale() throws {
        let fixture = try GitFixture(upstreamFiles: ["App/Coordinator.swift": lines(1...5)])
        
        let report = try check(fixture, registry: registry(budget: 2))
        
        #expect(report.violations.isEmpty)
        #expect(report.staleEntries == ["App/Coordinator.swift", "App/Hooks/NewHook.swift"])
    }
    
    @Test
    func fileOutsideTheRegistryFails() throws {
        let fixture = try GitFixture(upstreamFiles: ["App/Coordinator.swift": lines(1...5), "App/Other.swift": "a\n"])
        try fixture.commit(["App/Other.swift": "b\n"], message: "Fork")
        
        let report = try check(fixture, registry: registry(budget: 2))
        
        #expect(report.violations == [.notInRegistry(path: "App/Other.swift")])
        #expect(report.violations.first?.description.contains("App/Other.swift") == true)
    }
    
    @Test
    func exceededBudgetFails() throws {
        let fixture = try GitFixture(upstreamFiles: ["App/Coordinator.swift": lines(1...5)])
        try fixture.commit(["App/Coordinator.swift": lines(1...5, replacing: [2: "x", 3: "y"])], message: "Fork")
        
        let report = try check(fixture, registry: registry(budget: 2))
        
        #expect(report.violations == [.overBudget(path: "App/Coordinator.swift", changedLines: 4, budget: 2)])
    }
    
    @Test
    func autoMockableInAddedFileFails() throws {
        let fixture = try GitFixture(upstreamFiles: ["App/Coordinator.swift": lines(1...5)])
        try fixture.commit(["App/Hooks/NewHook.swift": "// sourcery: AutoMockable\nprotocol NewHookProtocol { }\n"], message: "Fork")
        
        let report = try check(fixture, registry: registry(budget: 2))
        
        #expect(report.violations == [.autoMockableInAddedFile(path: "App/Hooks/NewHook.swift")])
    }
    
    @Test
    func addedEntryForAnUpstreamFileFails() throws {
        let fixture = try GitFixture(upstreamFiles: ["App/Hooks/NewHook.swift": "upstream\n"])
        try fixture.commit(["App/Hooks/NewHook.swift": "changed\n"], message: "Fork")
        
        let report = try check(fixture, registry: registry(budget: 2))
        
        #expect(report.violations == [.addedFileExistsUpstream(path: "App/Hooks/NewHook.swift")])
    }
    
    @Test
    func totalBudgetOverTheLimitFails() throws {
        let fixture = try GitFixture(upstreamFiles: ["App/Coordinator.swift": lines(1...5)])
        
        let report = try check(fixture, registry: registry(budget: 10, limit: 5))
        
        #expect(report.violations == [.totalBudgetOverLimit(budget: 10, limit: 5)])
    }
    
    @Test
    func uncommittedChangesAreIgnored() throws {
        let fixture = try GitFixture(upstreamFiles: ["App/Coordinator.swift": lines(1...5), "Project.xcodeproj/project.pbxproj": "a\n"])
        try fixture.write("regenerated\n", to: "Project.xcodeproj/project.pbxproj")
        
        let report = try check(fixture, registry: registry(budget: 2))
        
        #expect(report.violations.isEmpty)
    }
    
    @Test
    func stagedMergeIsCheckedAgainstTheNewUpstream() throws {
        let fixture = try GitFixture(upstreamFiles: ["App/Coordinator.swift": lines(1...5), "App/Other.swift": "a\n"])
        try fixture.commit(["App/Coordinator.swift": lines(1...5, replacing: [3: "line 3.screenOverridable()"]),
                            "App/Other.swift": "fork edit\n"],
                           message: "Fork")
        try fixture.git.run(["switch", "--quiet", "upstream"])
        try fixture.commit(["App/Coordinator.swift": lines(1...5, replacing: [5: "upstream 5"])], message: "Upstream")
        try fixture.git.run(["switch", "--quiet", "main"])
        try fixture.git.run(["merge", "--quiet", "--no-ff", "--no-commit", "upstream"])
        
        let exceptions = try YAMLDecoder().decode(UpstreamExceptions.self, from: registry(budget: 2))
        let report = try UpstreamEditsChecker(git: fixture.git, registry: exceptions).check(base: "upstream", inIndex: true)
        
        #expect(report.usage == [.init(path: "App/Coordinator.swift", changedLines: 2, budget: 2)])
        #expect(report.violations == [.notInRegistry(path: "App/Other.swift")])
    }
    
    // MARK: - Helpers
    
    private func check(_ fixture: GitFixture, registry: String) throws -> UpstreamEditsChecker.Report {
        let exceptions = try YAMLDecoder().decode(UpstreamExceptions.self, from: registry)
        return try UpstreamEditsChecker(git: fixture.git, registry: exceptions).check(base: "upstream")
    }
    
    private func registry(budget: Int, limit: Int = 182) -> String {
        """
        total_budget_limit: \(limit)
        modified:
          - path: App/Coordinator.swift
            reason: pilot hook call
            max_changed_lines: \(budget)
            hook_lines:
              - .screenOverridable()
        added:
          - path: App/Hooks/NewHook.swift
            reason: upstream-style hook
        """
    }
}
