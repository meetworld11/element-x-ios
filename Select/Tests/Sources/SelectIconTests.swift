//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import SwiftUI
import Testing

struct SelectIconTests {
    @Test("Every icon is a template image in the asset catalogue", arguments: SelectIcon.allCases)
    func assetCatalog(icon: SelectIcon) throws {
        let image = try #require(UIImage(named: "SelectIcons/\(icon.rawValue)"))
        #expect(image.renderingMode == .alwaysTemplate)
    }
    
    @Test("The icons are the ones listed in icons.txt")
    func iconList() throws {
        let url = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../DesignSystem/icons.txt")
        let listed = try String(contentsOf: url, encoding: .utf8)
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && !$0.hasPrefix("#") }
        
        #expect(Set(listed) == Set(SelectIcon.allCases.map(\.rawValue)))
    }
}
