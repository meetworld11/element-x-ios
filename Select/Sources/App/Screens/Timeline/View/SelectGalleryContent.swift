//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The bubble's content for an album (Figma «Личный чат: фото и видео» 1:6555): square thumbnails, a tap opens the media.
///
/// The tiles are upstream's. Its grid isn't reused: it has a fixed width, wider than the Select bubble.
struct SelectGalleryContent: View {
    @Environment(\.timelineContext) private var context
    let item: GalleryRoomTimelineItem
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s8) {
            if item.content.items.allSatisfy({ $0.isImage || $0.isVideo }) {
                grid
            } else {
                GalleryListView(items: item.content.items,
                                mediaProvider: context?.mediaProvider,
                                contentScannerService: context?.contentScannerService,
                                onItemTap: openItem)
            }
            
            if let caption {
                Text(caption)
            }
        }
    }
    
    private var caption: AttributedString? {
        guard let caption = item.content.caption, !caption.isBlank else { return nil }
        return item.content.formattedCaption ?? AttributedString(caption)
    }
    
    private var grid: some View {
        let layout = SelectGalleryLayout(itemCount: item.content.items.count)
        return VStack(spacing: Spacing.s4) {
            ForEach(layout.rows, id: \.lowerBound) { row in
                HStack(spacing: Spacing.s4) {
                    ForEach(0..<layout.columnCount, id: \.self) { column in
                        let index = row.lowerBound + column
                        // An incomplete row keeps the columns.
                        Color.clear
                            .aspectRatio(1, contentMode: .fit)
                            .overlay {
                                if row.contains(index) {
                                    tile(at: index, overflowCount: layout.overflowCount)
                                }
                            }
                            .clipShape(RoundedRectangle(cornerRadius: Radius.inputCompact, style: .continuous))
                    }
                }
            }
        }
    }
    
    private func tile(at index: Int, overflowCount: Int) -> some View {
        GalleryItemTileView(item: item.content.items[index],
                            position: index + 1,
                            mediaProvider: context?.mediaProvider,
                            contentScannerService: context?.contentScannerService,
                            overflowCount: index == SelectGalleryLayout.maxVisibleCount - 1 ? overflowCount : 0) {
            openItem(at: index)
        }
        // The duration of a video has to fit the tile.
        .dynamicTypeSize(...DynamicTypeSize.large)
    }
    
    private func openItem(at index: Int) {
        context?.send(viewAction: .galleryItemTapped(.init(timelineItemID: item.id, mediaIndex: index)))
    }
}
