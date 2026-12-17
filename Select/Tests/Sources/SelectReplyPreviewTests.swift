//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Testing

struct SelectReplyPreviewTests {
    @Test("A quote shows the text, the caption of an attachment, or its kind when there is none")
    func text() {
        let photo = ImageRoomTimelineItemContent(filename: "IMG_0001.jpg", imageInfo: .mockImage, thumbnailInfo: nil)
        let photoWithCaption = ImageRoomTimelineItemContent(filename: "IMG_0001.jpg", caption: "Ужин в центре", imageInfo: .mockImage, thumbnailInfo: nil)
        let expectations: [(content: TimelineEventContent, text: String)] = [
            (.message(.text(.init(body: "Ужин в 21:00"))), "Ужин в 21:00"),
            (.message(.image(photoWithCaption)), "Ужин в центре"),
            (.message(.image(photo)), SL10n.screenSelectReplyPhoto),
            (.message(.gallery(.init(body: "", caption: " ", items: [.mockImage()]))), SL10n.screenSelectReplyAlbum),
            (.poll(question: "Кто идёт?"), "Кто идёт?"),
            (.liveLocation, SL10n.screenSelectReplyLocation),
            (.redacted, SL10n.screenSelectTimelineDeleted)
        ]
        
        for (content, text) in expectations {
            let preview = makePreview(.loaded(sender: .init(id: "@olga:select.test", displayName: "Ольга"), eventID: "$1", eventContent: content))
            
            #expect(preview?.sender == "Ольга")
            #expect(preview?.text == text)
        }
    }
    
    @Test("A sender without a name is shown by the ID")
    func senderWithoutName() {
        let preview = makePreview(.loaded(sender: .init(id: "@olga:select.test"), eventID: "$1", eventContent: .redacted))
        
        #expect(preview?.sender == "@olga:select.test")
    }
    
    @Test("There is nothing to show until the message is loaded")
    func notLoaded() {
        #expect(makePreview(.notLoaded(eventID: "$1")) == nil)
        #expect(makePreview(.loading(eventID: "$1")) == nil)
        #expect(makePreview(.error(eventID: "$1", message: "")) == nil)
    }
    
    private func makePreview(_ details: TimelineItemReplyDetails) -> SelectReplyPreview? {
        SelectReplyPreview(details, in: TimelineViewModel.mock.context.viewState)
    }
}
