//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Testing

struct SelectGalleryLayoutTests {
    @Test("Up to three photos share a row, four make a square, more go three in a row",
          arguments: [(0, []), (1, [0..<1]), (2, [0..<2]), (3, [0..<3]), (4, [0..<2, 2..<4]), (5, [0..<3, 3..<5]), (9, [0..<3, 3..<6, 6..<9])] as [(Int, [Range<Int>])])
    func rows(itemCount: Int, rows: [Range<Int>]) {
        let layout = SelectGalleryLayout(itemCount: itemCount)
        
        #expect(layout.rows == rows)
        #expect(layout.overflowCount == 0)
    }
    
    @Test("A long album shows nine tiles, the last one with the number of the items it stands for")
    func overflow() {
        let layout = SelectGalleryLayout(itemCount: 12)
        
        #expect(layout.rows.last == 6..<9)
        #expect(layout.overflowCount == 4)
    }
    
    @Test("Files among the photos make the album a list")
    func grid() {
        #expect(SelectGalleryLayout.isGrid([.mockImage(index: 0), .mockVideo(index: 1)]))
        #expect(!SelectGalleryLayout.isGrid([.mockImage(index: 0), .mockFile(index: 1, filename: "Меню.pdf")]))
    }
}
