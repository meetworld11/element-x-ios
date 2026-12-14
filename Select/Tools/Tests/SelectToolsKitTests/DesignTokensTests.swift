//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
@testable import SelectToolsKit
import Testing

struct DesignTokensTests {
    @Test
    func swiftDeclaresEveryToken() throws {
        let source = try makeTokens().generatedSwift()
        
        #expect(source.contains("    let bgScreen = Color(\"Select/bgScreen\")"))
        #expect(source.contains("    /// Provisional: Ждёт дизайнера."))
        #expect(source.contains("    static let s4: CGFloat = 4"))
        #expect(source.contains("    static let bubbleTail: CGFloat = 4"))
        #expect(source.contains("    let titleLarge = Font.system(.largeTitle, weight: .bold)"))
        #expect(source.contains("SelectShadowLayer(color: Color(.sRGB, red: 0.078, green: 0.137, blue: 0.110, opacity: 0.12), radius: 8, x: 0, y: 4)"))
    }
    
    @Test
    func colorSetsHaveLightAndDarkValues() throws {
        let files = try makeTokens().generatedFiles(swiftFileName: "Tokens.swift", catalogName: "Colors.xcassets")
        let colorSet = try #require(files["Colors.xcassets/Select/bgWarning.colorset/Contents.json"])
        
        #expect(files.keys.sorted() == ["Colors.xcassets/Contents.json",
                                        "Colors.xcassets/Select/Contents.json",
                                        "Colors.xcassets/Select/bgScreen.colorset/Contents.json",
                                        "Colors.xcassets/Select/bgWarning.colorset/Contents.json",
                                        "Tokens.swift"])
        #expect(files["Colors.xcassets/Select/Contents.json"]?.contains("\"provides-namespace\" : true") == true)
        #expect(colorSet.contains("\"alpha\" : \"0.200\""))
        #expect(colorSet.contains("\"alpha\" : \"0.160\""))
        #expect(colorSet.contains("\"red\" : \"0xF4\""))
        #expect(colorSet.components(separatedBy: "\"value\" : \"dark\"").count == 2)
        #expect(try JSONSerialization.jsonObject(with: Data(colorSet.utf8)) is [String: Any])
    }
    
    @Test
    func invalidValuesThrow() throws {
        #expect(throws: DesignTokens.TokenError.self) { try DesignTokens.components(of: "#FFF") }
        #expect(throws: DesignTokens.TokenError.self) { try DesignTokens.components(of: "FFFFFFF") }
        
        let tokens = try makeTokens(textStyle: "huge")
        #expect(throws: DesignTokens.TokenError.self) { try tokens.generatedSwift() }
    }
    
    // MARK: - Helpers
    
    private func makeTokens(textStyle: String = "largeTitle") throws -> DesignTokens {
        try JSONDecoder().decode(DesignTokens.self, from: Data("""
        {
          "colors": [
            { "figma": "bg/screen", "swift": "bgScreen", "description": "Фон", "light": "#FFFFFF", "dark": "#0F1A16" },
            { "figma": "bg/warning", "swift": "bgWarning", "description": "Предупреждение", "light": "#F4B23A", "lightAlpha": 0.2,
              "dark": "#F4B23A", "darkAlpha": 0.16, "provisional": "Ждёт дизайнера" }
          ],
          "spacing": [{ "figma": "space/4", "swift": "s4", "value": 4 }],
          "radii": [{ "figma": "radius/bubble-tail", "swift": "bubbleTail", "value": 4 }],
          "textStyles": [{ "figma": "Title/Large", "swift": "titleLarge", "size": 34, "weight": "bold", "textStyle": "\(textStyle)" }],
          "shadows": [{ "figma": "Shadow/Toast", "swift": "toast", "layers": [{ "color": "#14231C", "alpha": 0.12, "x": 0, "y": 4, "blur": 16 }] }]
        }
        """.utf8))
    }
}
