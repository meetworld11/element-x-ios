//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import UniformTypeIdentifiers

/// A single photo or video of the timeline, as its bubble needs it (Figma 1:6555).
struct SelectMedia {
    let itemID: TimelineItemIdentifier
    let isVideo: Bool
    let source: MediaSourceProxy
    /// The picture in the bubble; a video may have none.
    let preview: ImageInfoProxy?
    let blurhash: String?
    let caption: AttributedString?
    let isSending: Bool
    
    init(_ item: ImageRoomTimelineItem) {
        itemID = item.id
        isVideo = false
        source = item.content.imageInfo.source
        // The thumbnail of a GIF doesn't move.
        preview = item.content.contentType == .gif ? item.content.imageInfo : item.content.thumbnailInfo ?? item.content.imageInfo
        blurhash = item.content.blurhash
        caption = SelectMessageText.caption(item.content.caption, formatted: item.content.formattedCaption)
        isSending = item.properties.deliveryStatus == .sending
    }
    
    init(_ item: VideoRoomTimelineItem) {
        itemID = item.id
        isVideo = true
        source = item.content.videoInfo.source
        preview = item.content.thumbnailInfo
        blurhash = item.content.blurhash
        caption = SelectMessageText.caption(item.content.caption, formatted: item.content.formattedCaption)
        isSending = item.properties.deliveryStatus == .sending
    }
}

/// A file or an audio recording of the timeline, as its bubble needs it (Figma 1:6625).
struct SelectFile {
    let itemID: TimelineItemIdentifier
    let filename: String
    let detail: String
    let isPDF: Bool
    let source: MediaSourceProxy?
    let thumbnailSource: MediaSourceProxy?
    let caption: AttributedString?
    
    init(_ item: FileRoomTimelineItem) {
        itemID = item.id
        filename = item.content.filename
        detail = Self.detail(filename: filename, size: item.content.fileSize)
        isPDF = (item.content.contentType ?? UTType(filenameExtension: (filename as NSString).pathExtension))?.conforms(to: .pdf) == true
        source = item.content.source
        thumbnailSource = item.content.thumbnailSource
        caption = SelectMessageText.caption(item.content.caption, formatted: item.content.formattedCaption)
    }
    
    init(_ item: AudioRoomTimelineItem) {
        itemID = item.id
        filename = item.content.filename
        detail = Self.detail(filename: filename, size: item.content.fileSize)
        isPDF = false
        source = item.content.source
        thumbnailSource = nil
        caption = SelectMessageText.caption(item.content.caption, formatted: item.content.formattedCaption)
    }
    
    /// The size, or the type when the size is unknown.
    static func detail(filename: String, size: UInt?) -> String {
        size?.formatted(.byteCount(style: .file)) ?? (filename as NSString).pathExtension.uppercased()
    }
}
