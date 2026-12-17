//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Foundation
import Testing

struct SelectMediaUploadPreviewTests {
    @Test("The picked files keep their order and are told apart by type; the first one is on show")
    func files() {
        let urls = ["photo.JPG", "clip.mov", "menu.pdf", "unknown"].map { URL(filePath: "/tmp/\($0)") }
        
        let model = SelectMediaUploadPreviewModel(urls: urls)
        
        #expect(model.files.map(\.url) == urls)
        #expect(model.files.map(\.kind) == [.photo, .video, .document, .document])
        #expect(model.selectedID == model.files.first?.id)
    }
    
    @Test("A file without a picture ends the loading all the same")
    func missingPicture() async {
        let model = SelectMediaUploadPreviewModel(urls: [URL(filePath: "/tmp/\(UUID().uuidString).pdf")])
        #expect(model.isLoading)
        
        await model.loadPictures(scale: 1)
        
        #expect(!model.isLoading)
        #expect(model.pictures.isEmpty)
    }
    
    @Test("A GIF is a photo that moves")
    func gif() {
        let files = SelectMediaUploadPreviewModel(urls: [URL(filePath: "/tmp/cat.gif"), URL(filePath: "/tmp/cat.png")]).files
        
        #expect(files.map(\.kind) == [.photo, .photo])
        #expect(files.map(\.isGIF) == [true, false])
    }
    
    @Test("«Отправить» sends the photo with its caption and closes the screen")
    func send() async throws {
        let sender = TimelineControllerMock(.init())
        var captions: [String?] = []
        sender.sendMediaCaptionGalleryEnabledClosure = { mediaInfos, caption, _ in
            captions.append(caption)
            return .success(mediaInfos.count)
        }
        let viewModel = try makeViewModel(sender: sender)
        let screen = SelectMediaUploadPreviewScreen(context: viewModel.context)
        viewModel.context.caption = NSAttributedString(string: "Ужин в 21:00")
        
        let dismissed = deferFulfillment(viewModel.actions) { action in
            if case .dismiss(sentRoomCount: 1) = action {
                true
            } else {
                false
            }
        }
        screen.send()
        try await dismissed.fulfill()
        
        #expect(captions == ["Ужин в 21:00"])
    }
    
    @Test("«Отмена» closes the screen and sends nothing")
    func cancel() async throws {
        let sender = TimelineControllerMock(.init())
        let viewModel = try makeViewModel(sender: sender)
        let screen = SelectMediaUploadPreviewScreen(context: viewModel.context)
        
        let dismissed = deferFulfillment(viewModel.actions) { action in
            if case .dismiss(sentRoomCount: nil) = action {
                true
            } else {
                false
            }
        }
        screen.cancel()
        try await dismissed.fulfill()
        
        #expect(!sender.sendMediaCaptionGalleryEnabledCalled)
    }
    
    // MARK: - Helpers
    
    private func makeViewModel(sender: TimelineControllerMock) throws -> MediaUploadPreviewScreenViewModel {
        let photoURL = try #require(Bundle.main.url(forResource: "preview_image", withExtension: "jpg"))
        return MediaUploadPreviewScreenViewModel(mediaURLs: [photoURL],
                                                 caption: nil,
                                                 title: nil,
                                                 shouldShowCaptionWarning: true,
                                                 galleryEnabled: false,
                                                 mediaUploadingPreprocessor: MediaUploadingPreprocessor(userSettings: .mock()),
                                                 mediaSenders: [sender],
                                                 clientProxy: ClientProxyMock(.init()),
                                                 userIndicatorController: UserIndicatorControllerMock())
    }
}
