//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import SelectToolsKit
import Testing
import Yams

struct ReplacedViewsTests {
    @Test
    func generatedSwiftListsEveryType() throws {
        let manifest = try YAMLDecoder().decode(ReplacedViews.self, from: """
        views:
          - type: HomeScreen
            upstream: [A.swift]
            replacement: B.swift
          - type: RoomScreen
            upstream: [C.swift]
            replacement: D.swift
        """)
        
        let source = manifest.generatedSwift()
        
        #expect(source.contains("enum SelectReplacedViews"))
        #expect(source.contains("        HomeScreen.self,\n        RoomScreen.self\n"))
    }
}
