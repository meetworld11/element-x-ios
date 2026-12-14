//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
@testable import SelectToolsKit
import Testing

struct CoverageReportTests {
    @Test
    func countsOnlySelectLogic() throws {
        let json = """
        {"targets": [
          {"name": "Select.app", "files": [
            {"path": "/repo/Select/Sources/App/Hooks/SelectHooks.swift", "coveredLines": 8, "executableLines": 10},
            {"path": "/repo/Select/Sources/App/Runtime/SelectRuntime.swift", "coveredLines": 2, "executableLines": 10},
            {"path": "/repo/Select/Sources/App/Screens/HomeScreen/View/SelectHomeScreen.swift", "coveredLines": 0, "executableLines": 50},
            {"path": "/repo/Select/Sources/App/Testing/SelectMockFactory.swift", "coveredLines": 0, "executableLines": 40},
            {"path": "/repo/Select/Generated/Strings+Select.swift", "coveredLines": 0, "executableLines": 30},
            {"path": "/repo/ElementX/Sources/Screens/HomeScreen/HomeScreen.swift", "coveredLines": 0, "executableLines": 99}
          ]},
          {"name": "SelectUnitTests.xctest", "files": [
            {"path": "/repo/Select/Sources/App/Hooks/SelectHooks.swift", "coveredLines": 8, "executableLines": 10}
          ]}
        ]}
        """
        
        let report = try CoverageReport(xccovJSON: Data(json.utf8))
        
        #expect(report.files.map(\.path) == ["/repo/Select/Sources/App/Hooks/SelectHooks.swift", "/repo/Select/Sources/App/Runtime/SelectRuntime.swift"])
        #expect(report.coveredLines == 10)
        #expect(report.executableLines == 20)
        #expect(report.ratio == 0.5)
    }
    
    @Test
    func nothingToCoverCountsAsCovered() throws {
        let report = try CoverageReport(xccovJSON: Data(#"{"targets": []}"#.utf8))
        
        #expect(report.ratio == 1)
    }
}
