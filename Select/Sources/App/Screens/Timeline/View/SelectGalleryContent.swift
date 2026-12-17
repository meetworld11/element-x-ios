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
    @EnvironmentObject private var context: TimelineViewModel.Context
    @Environment(\.shouldAutomaticallyLoadImages) private var loadsAutomatically
    @State private var isRevealed = false
    let item: GalleryRoomTimelineItem
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s8) {
            if isGrid {
                if loadsAutomatically || isRevealed {
                    grid
                        .environment(\.shouldAutomaticallyLoadImages, true)
                } else {
                    hiddenGrid
                }
            } else {
                GalleryListView(items: item.content.items,
                                mediaProvider: context.mediaProvider,
                                contentScannerService: context.contentScannerService,
                                onItemTap: openItem)
            }
            
            if let caption {
                SelectMessageBody(text: caption)
                    .padding(.horizontal, isGrid ? Spacing.s8 : 0)
            }
        }
    }
    
    private var caption: AttributedString? {
        SelectMessageText.caption(item.content.caption, formatted: item.content.formattedCaption)
    }
    
    private var isGrid: Bool {
        SelectGalleryLayout.isGrid(item.content.items)
    }
    
    private var grid: some View {
        tiles { index, overflowCount in
            tile(at: index, overflowCount: overflowCount)
        }
    }
    
    /// One button for the album: upstream's, on every photo, is wider than a tile.
    private var hiddenGrid: some View {
        // Not `bgInput`: in the dark theme it's the colour of the incoming bubble.
        tiles { _, _ in Color.select.bgTimeline }
            .accessibilityHidden(true)
            .overlay {
                Button(SL10n.actionSelectShow) { isRevealed = true }
                    .buttonStyle(.select(size: .capsule))
            }
    }
    
    private func tiles(@ViewBuilder _ tile: @escaping (_ index: Int, _ overflowCount: Int) -> some View) -> some View {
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
                                    tile(index, layout.overflowCount)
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
                            mediaProvider: context.mediaProvider,
                            contentScannerService: context.contentScannerService,
                            overflowCount: index == SelectGalleryLayout.maxVisibleCount - 1 ? overflowCount : 0) {
            openItem(at: index)
        }
        // The duration of a video has to fit the tile.
        .dynamicTypeSize(...DynamicTypeSize.large)
    }
    
    private func openItem(at index: Int) {
        context.send(viewAction: .galleryItemTapped(.init(timelineItemID: item.id, mediaIndex: index)))
    }
}
