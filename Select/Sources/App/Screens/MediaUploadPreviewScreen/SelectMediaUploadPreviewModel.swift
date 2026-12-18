//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import QuickLookThumbnailing
import SwiftUI
import UniformTypeIdentifiers

/// The files picked for a chat and the one on show; what is sent stays in the upstream view model.
@Observable
final class SelectMediaUploadPreviewModel {
    struct File: Identifiable {
        enum Kind {
            case photo
            case video
            case document
        }
        
        let id: Int
        let url: URL
        let kind: Kind
        let isGIF: Bool
        
        init(id: Int, url: URL) {
            self.id = id
            self.url = url
            let type = UTType(filenameExtension: url.pathExtension)
            isGIF = type?.conforms(to: .gif) == true
            kind = if type?.conforms(to: .image) == true {
                .photo
            } else {
                type?.conforms(to: .movie) == true ? .video : .document
            }
        }
        
        var kindTitle: String {
            switch kind {
            case .photo: SL10n.screenSelectReplyPhoto
            case .video: SL10n.screenSelectReplyVideo
            case .document: SL10n.screenSelectComposerFile
            }
        }
    }
    
    let files: [File]
    var selectedID = 0
    /// A document may have none.
    private(set) var pictures: [Int: UIImage]
    private(set) var isLoading = true
    
    /// `pictures` are for previews.
    init(urls: [URL], pictures: [Int: UIImage] = [:]) {
        files = urls.enumerated().map { File(id: $0.offset, url: $0.element) }
        self.pictures = pictures
    }
    
    /// Draws the photos, the first frames and the first pages at most as large as the screen.
    func loadPictures(scale: CGFloat) async {
        for file in files where pictures[file.id] == nil {
            let request = QLThumbnailGenerator.Request(fileAt: file.url, size: CGSize(width: 400, height: 800), scale: scale, representationTypes: .thumbnail)
            do {
                pictures[file.id] = try await QLThumbnailGenerator.shared.generateBestRepresentation(for: request).uiImage
            } catch {
                // Not the error itself: it names the file.
                MXLog.info("No picture for a picked file of kind \(file.kind)")
            }
        }
        isLoading = false
    }
}
