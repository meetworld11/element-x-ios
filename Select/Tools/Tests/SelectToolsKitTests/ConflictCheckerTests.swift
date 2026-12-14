//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
@testable import SelectToolsKit
import Testing
import Yams

struct ConflictCheckerTests {
    @Test
    func conflictOnAHookLinePasses() throws {
        let fixture = try conflictingFixture(ourLine: "        HomeScreen().screenOverridable()", theirLine: "        AnyView(HomeScreen(title: true))")
        
        let violations = try checker(fixture).check()
        
        #expect(try checker(fixture).conflictedPaths() == ["App/Coordinator.swift"])
        #expect(violations.isEmpty)
    }
    
    @Test
    func conflictElsewhereFails() throws {
        let fixture = try conflictingFixture(ourLine: "        let ours = 1", theirLine: "        let theirs = 2")
        
        let violations = try checker(fixture).check()
        
        #expect(violations == [.hunkWithoutHookLine(path: "App/Coordinator.swift", line: 3)])
    }
    
    @Test
    func conflictInAnUnregisteredFileFails() throws {
        let fixture = try GitFixture(upstreamFiles: ["App/Other.swift": "a\n"])
        try fixture.commit(["App/Other.swift": "ours\n"], message: "Fork")
        try fixture.git.run(["switch", "--quiet", "upstream"])
        try fixture.commit(["App/Other.swift": "theirs\n"], message: "Upstream")
        try fixture.git.run(["switch", "--quiet", "main"])
        _ = try fixture.git.runAllowingFailure(["merge", "--no-commit", "upstream"])
        
        let violations = try checker(fixture).check()
        
        #expect(violations == [.notInRegistry(path: "App/Other.swift")])
    }
    
    // MARK: - Helpers
    
    private func conflictingFixture(ourLine: String, theirLine: String) throws -> GitFixture {
        let base = "func toPresentable() {\n        AnyView(HomeScreen())\n}\n"
        let fixture = try GitFixture(upstreamFiles: ["App/Coordinator.swift": "// header\n" + base])
        try fixture.commit(["App/Coordinator.swift": "// header\nfunc toPresentable() {\n\(ourLine)\n}\n"], message: "Fork")
        try fixture.git.run(["switch", "--quiet", "upstream"])
        try fixture.commit(["App/Coordinator.swift": "// header\nfunc toPresentable() {\n\(theirLine)\n}\n"], message: "Upstream")
        try fixture.git.run(["switch", "--quiet", "main"])
        _ = try fixture.git.runAllowingFailure(["merge", "--no-commit", "upstream"])
        return fixture
    }
    
    private func checker(_ fixture: GitFixture) throws -> ConflictChecker {
        let registry = try YAMLDecoder().decode(UpstreamExceptions.self, from: """
        total_budget_limit: 182
        modified:
          - path: App/Coordinator.swift
            reason: pilot hook call
            max_changed_lines: 2
            hook_lines:
              - .screenOverridable()
        """)
        return ConflictChecker(git: fixture.git, registry: registry)
    }
}
