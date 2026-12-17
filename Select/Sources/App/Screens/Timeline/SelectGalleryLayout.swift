//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// The grid of an album: up to three tiles in a row, four tiles as a square; the last tile of a long album counts the rest.
struct SelectGalleryLayout: Equatable {
    static let maxVisibleCount = 9
    
    let columnCount: Int
    /// The positions of the items in each row.
    let rows: [Range<Int>]
    /// The number on the last tile: the items that aren't visible and the one under it.
    let overflowCount: Int
    
    /// Files among the photos make the album a list.
    static func isGrid(_ items: [GalleryItem]) -> Bool {
        items.allSatisfy { $0.isImage || $0.isVideo }
    }
    
    init(itemCount: Int) {
        let visibleCount = min(itemCount, Self.maxVisibleCount)
        let columnCount = visibleCount == 4 ? 2 : min(visibleCount, 3)
        self.columnCount = columnCount
        rows = stride(from: 0, to: visibleCount, by: max(columnCount, 1)).map { $0..<min($0 + columnCount, visibleCount) }
        overflowCount = itemCount > Self.maxVisibleCount ? itemCount - Self.maxVisibleCount + 1 : 0
    }
}
