//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// How wide the bubbles are and how large the photos in them (Figma 1:560, 1:689, 1:6555, 1:6983; the frames are 402 pt wide).
enum SelectBubbleLayout {
    /// A text longer than this gets the wider bubble of a letter (1:6983).
    static let longTextLength = 200
    static let maxMediaHeight: CGFloat = 360
    static let minMediaSide: CGFloat = 120
    /// A photo or a video of unknown size.
    static let defaultMediaSize = CGSize(width: 240, height: 180)
    
    static func maxWidth(isDM: Bool, isOutgoing: Bool, textLength: Int = 0) -> CGFloat {
        if textLength > longTextLength {
            341
        } else if isDM {
            289
        } else {
            isOutgoing ? 311 : 271
        }
    }
    
    /// The size of a photo in its proportions; very long and very small ones are cropped or enlarged to a size one can tap.
    static func mediaSize(of size: CGSize?, maxWidth: CGFloat) -> CGSize {
        guard let size, size.width > 0, size.height > 0 else { return defaultMediaSize }
        let scale = min(1, maxWidth / size.width, maxMediaHeight / size.height)
        return CGSize(width: min(max(size.width * scale, minMediaSide), maxWidth).rounded(),
                      height: min(max(size.height * scale, minMediaSide), maxMediaHeight).rounded())
    }
}
