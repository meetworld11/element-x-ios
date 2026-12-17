//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

// MARK: - Previews

/// The photos picked for a chat before sending (Figma «Предпросмотр фото» 1:6495): the upstream screen in the Select theme.
///
/// The app always presents it dark, so the dark variant is the one to compare. Quick Look draws the photo in its own process,
/// outside the snapshot.
struct SelectMediaUploadPreview_Previews: PreviewProvider, TestablePreview {
    static let viewModel = MediaUploadPreviewScreenViewModel(mediaURLs: ["preview_image", "preview_video"].compactMap { Bundle.main.url(forResource: $0, withExtension: "jpg") },
                                                             caption: nil,
                                                             title: nil,
                                                             shouldShowCaptionWarning: true,
                                                             galleryEnabled: false,
                                                             mediaUploadingPreprocessor: MediaUploadingPreprocessor(userSettings: .mock()),
                                                             mediaSenders: [TimelineControllerMock(.init())],
                                                             clientProxy: ClientProxyMock(.init()),
                                                             userIndicatorController: UserIndicatorControllerMock())
    
    static var previews: some View {
        MediaUploadPreviewScreen(context: viewModel.context)
    }
}
