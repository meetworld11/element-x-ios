//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
@testable import SelectToolsKit
import Testing
import Yams

struct DriftReporterTests {
    @Test
    func changedReplacedViewIsReportedWithItsDiff() throws {
        let fixture = try GitFixture(upstreamFiles: upstreamFiles)
        try fixture.git.run(["tag", "release/1"])
        try fixture.git.run(["switch", "--quiet", "upstream"])
        try fixture.commit(["App/Home/HomeScreen.swift": "struct HomeScreen { let badge = true }\n"], message: "Upstream change")
        try fixture.git.run(["tag", "release/2"])
        
        let report = try reporter(fixture).report(from: "release/1", to: "release/2")
        
        #expect(report.contains("## HomeScreen"))
        #expect(report.contains("+struct HomeScreen { let badge = true }"))
        #expect(!report.contains("## RoomScreen"))
    }
    
    @Test
    func newUpstreamHookIsReported() throws {
        let fixture = try GitFixture(upstreamFiles: upstreamFiles)
        try fixture.git.run(["tag", "release/1"])
        try fixture.commit(["ElementX/Sources/AppHooks/Hooks/SettingsScreenHook.swift": "protocol SettingsScreenHookProtocol { }\n"], message: "Upstream hook")
        
        let report = try reporter(fixture).report(from: "release/1", to: "HEAD")
        
        #expect(report.contains("## Новые upstream-хуки"))
        #expect(report.contains("SettingsScreenHook.swift"))
    }
    
    @Test
    func unchangedRangeGivesAnEmptyReport() throws {
        let fixture = try GitFixture(upstreamFiles: upstreamFiles)
        try fixture.git.run(["tag", "release/1"])
        try fixture.commit(["App/Unrelated.swift": "// other upstream work\n"], message: "Unrelated")
        
        let report = try reporter(fixture).report(from: "release/1", to: "HEAD")
        
        #expect(report.isEmpty)
    }
    
    // MARK: - Helpers
    
    private let upstreamFiles = ["App/Home/HomeScreen.swift": "struct HomeScreen { }\n",
                                 "App/Room/RoomScreen.swift": "struct RoomScreen { }\n"]
    
    private func reporter(_ fixture: GitFixture) throws -> DriftReporter {
        let manifest = try YAMLDecoder().decode(ReplacedViews.self, from: """
        views:
          - type: HomeScreen
            upstream: [App/Home/HomeScreen.swift]
            replacement: Select/Home.swift
          - type: RoomScreen
            upstream: [App/Room/RoomScreen.swift]
            replacement: Select/Room.swift
        """)
        return DriftReporter(git: fixture.git, manifest: manifest)
    }
}
