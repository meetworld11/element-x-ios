//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import SwiftUI
import Testing

struct SelectIconTests {
    @Test
    func everyIconIsInTheAssetCatalog() {
        for icon in SelectIcon.allCases {
            let image = UIImage(named: "SelectIcons/\(icon.rawValue)")
            #expect(image != nil, "\(icon.rawValue) is missing from SelectIcons.xcassets")
            #expect(image?.renderingMode == .alwaysTemplate, "\(icon.rawValue) must be a template image")
        }
    }
    
    @Test
    func iconsMatchTheIconList() throws {
        let url = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../DesignSystem/icons.txt")
        let listed = try String(contentsOf: url, encoding: .utf8)
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && !$0.hasPrefix("#") }
        
        #expect(Set(listed) == Set(SelectIcon.allCases.map(\.rawValue)))
    }
}
