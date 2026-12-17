//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import SwiftUI
import Testing

struct SelectTimelineItemViewHookTests {
    @Test("Registering Select replaces the upstream item views; reset gives them back")
    func registration() {
        defer { TimelineItemViewHooks.reset() }
        #expect(TimelineItemViewHooks.hook is DefaultTimelineItemViewHook)
        
        SelectHooks.register(on: AppHooks(), dependencies: .init(runtime: SelectRuntime(), serverName: "select.test",
                                                                 apiClientFactory: .mock(SelectAPIClientMock(.existingUser))))
        #expect(TimelineItemViewHooks.hook is SelectTimelineItemViewHook)
        ScreenViewHooks.reset()
    }
    
    @Test("Messages, system rows and the types Select doesn't draw each get a Select view")
    func views() {
        let hook = SelectTimelineItemViewHook(runtime: SelectRuntime())
        let olga = TimelineItemSender(id: "@olga:select.test", displayName: "Ольга Соколова")
        let audio = AudioRoomTimelineItemContent(filename: "voice.ogg", duration: 14, waveform: .mockWaveform, source: nil, fileSize: nil, contentType: nil)
        let types: [RoomTimelineItemType] = [
            .separator(.init(id: .virtual(uniqueID: .init("separator")), timestamp: .mock)),
            .text(TextRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: false, isEditable: false, canBeRepliedTo: true,
                                       sender: olga, content: .init(body: "Привет"),
                                       properties: .init(replyDetails: .loading(eventID: "$dinner")))),
            .gallery(GalleryRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: false, isEditable: false, canBeRepliedTo: true,
                                             sender: olga, content: .init(body: "Фото", items: (0..<3).map { .mockImage(index: $0) }))),
            .notice(NoticeRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: false, isEditable: false, canBeRepliedTo: true,
                                           sender: olga, content: .init(body: "Уведомление"))),
            .emote(EmoteRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: false, isEditable: false, canBeRepliedTo: true,
                                         sender: olga, content: .init(body: "машет"))),
            .state(StateRoomTimelineItem(id: .randomEvent, body: "Ирина вступила", timestamp: .mock, isOutgoing: false,
                                         isEditable: false, canBeRepliedTo: false, sender: olga)),
            .redacted(RedactedRoomTimelineItem(id: .randomEvent, body: "", timestamp: .mock, isOutgoing: false, isEditable: false,
                                               canBeRepliedTo: false, sender: olga)),
            .unsupported(UnsupportedRoomTimelineItem(id: .randomEvent, body: "", eventType: "m.custom", error: "",
                                                     timestamp: .mock, isOutgoing: false, isEditable: false, canBeRepliedTo: true, sender: olga)),
            .location(LocationRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: true, isEditable: false, canBeRepliedTo: true,
                                               sender: olga, content: .init(body: "Геолокация"))),
            .image(ImageRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: false, isEditable: false, canBeRepliedTo: true, sender: olga,
                                         content: .init(filename: "photo.jpg", caption: "Ужин", imageInfo: .mockImage, thumbnailInfo: .mockThumbnail))),
            .video(VideoRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: true, isEditable: false, canBeRepliedTo: true, sender: olga,
                                         content: .init(filename: "video.mp4", videoInfo: .mockVideo, thumbnailInfo: nil),
                                         properties: .init(deliveryStatus: .sending))),
            .file(FileRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: false, isEditable: false, canBeRepliedTo: true, sender: olga,
                                       content: .init(filename: "Меню.pdf", source: nil, fileSize: 2_400_000, thumbnailSource: nil, contentType: .pdf))),
            .audio(AudioRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: false, isEditable: false, canBeRepliedTo: true, sender: olga,
                                         content: audio)),
            .voice(VoiceMessageRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: false, isEditable: false, canBeRepliedTo: true, sender: olga,
                                                content: audio)),
            .readMarker(ReadMarkerRoomTimelineItem(id: .randomVirtual)),
            .encrypted(EncryptedRoomTimelineItem(id: .randomEvent, body: "", encryptionType: .unknown, timestamp: .mock, isOutgoing: false,
                                                 isEditable: false, canBeRepliedTo: false, sender: olga)),
            .callNotification(CallNotificationRoomTimelineItem(id: .randomEvent, timestamp: .mock, sender: olga, isDM: false, isVoiceCall: false,
                                                               callState: .tombstoned(isDeclinedByMe: false, isDeclined: false)))
        ]
        let context = TimelineViewModel.mock.context
        
        for type in types {
            let view = hook.view(for: RoomTimelineItemViewState(type: type, groupStyle: .single), original: AnyView(EmptyView()))
            _ = ImageRenderer(content: view.environment(\.timelineContext, context).environmentObject(context)).uiImage
        }
    }
}
