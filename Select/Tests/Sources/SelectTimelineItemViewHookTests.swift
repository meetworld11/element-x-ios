//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import SwiftUI
import Testing

final class SelectTimelineItemViewHookTests {
    init() {
        SelectHooks.reset()
    }
    
    isolated deinit {
        SelectHooks.reset()
    }
    
    @Test("Registering Select replaces the upstream item views; reset gives them back")
    func registration() {
        #expect(TimelineItemViewHooks.hook is DefaultTimelineItemViewHook)
        
        SelectHooks.register(on: AppHooks(), dependencies: .init(runtime: SelectRuntime(), serverName: "select.test",
                                                                 apiClientFactory: .mock(SelectAPIClientMock(.existingUser))))
        #expect(TimelineItemViewHooks.hook is SelectTimelineItemViewHook)
        
        TimelineItemViewHooks.reset()
        #expect(TimelineItemViewHooks.hook is DefaultTimelineItemViewHook)
    }
    
    @Test("Messages, system rows and the types Select doesn't draw each get their own Select view")
    func views() throws {
        let hook = SelectTimelineItemViewHook(runtime: SelectRuntime())
        let olga = TimelineItemSender(id: "@olga:select.test", displayName: "Ольга Соколова")
        let audio = AudioRoomTimelineItemContent(filename: "voice.ogg", duration: 14, waveform: .mockWaveform, source: nil, fileSize: nil, contentType: nil)
        let expectations: [(type: RoomTimelineItemType, view: String)] = [
            (.separator(.init(id: .virtual(uniqueID: .init("separator")), timestamp: .mock)),
             "SelectTimelineStart<SelectTimelineDateChip>"),
            (.text(TextRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: false, isEditable: false, canBeRepliedTo: true,
                                        sender: olga, content: .init(body: "Привет"),
                                        properties: .init(replyDetails: .loading(eventID: "$dinner")))),
             "SelectTimelineMessage<SelectMessageBody>"),
            (.gallery(GalleryRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: false, isEditable: false, canBeRepliedTo: true,
                                              sender: olga, content: .init(body: "Фото", items: (0..<3).map { .mockImage(index: $0) }))),
             "SelectTimelineMessage<SelectGalleryContent>"),
            (.notice(NoticeRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: false, isEditable: false, canBeRepliedTo: true,
                                            sender: olga, content: .init(body: "Уведомление"))),
             "SelectTimelineMessage<SelectMessageBody>"),
            (.emote(EmoteRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: false, isEditable: false, canBeRepliedTo: true,
                                          sender: olga, content: .init(body: "машет"))),
             "SelectTimelineMessage<ModifiedContent<SelectMessageBody"),
            (.state(StateRoomTimelineItem(id: .randomEvent, body: "Ирина вступила", timestamp: .mock, isOutgoing: false,
                                          isEditable: false, canBeRepliedTo: false, sender: olga)),
             "SelectTimelineEvents"),
            (.redacted(RedactedRoomTimelineItem(id: .randomEvent, body: "", timestamp: .mock, isOutgoing: false, isEditable: false,
                                                canBeRepliedTo: false, sender: olga)),
             "SelectTimelineMessage<ModifiedContent<SelectTextWithTime"),
            (.unsupported(UnsupportedRoomTimelineItem(id: .randomEvent, body: "", eventType: "m.custom", error: "",
                                                      timestamp: .mock, isOutgoing: false, isEditable: false, canBeRepliedTo: true, sender: olga)),
             "SelectTimelineMessage<SelectTimelineFallbackContent>"),
            (.location(LocationRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: true, isEditable: false, canBeRepliedTo: true,
                                                sender: olga, content: .init(body: "Геолокация"))),
             "SelectTimelineMessage<SelectTimelineFallbackContent>"),
            (.image(ImageRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: false, isEditable: false, canBeRepliedTo: true, sender: olga,
                                          content: .init(filename: "photo.jpg", caption: "Ужин", imageInfo: .mockImage, thumbnailInfo: .mockThumbnail))),
             "SelectTimelineMessage<SelectMediaContent>"),
            (.video(VideoRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: true, isEditable: false, canBeRepliedTo: true, sender: olga,
                                          content: .init(filename: "video.mp4", videoInfo: .mockVideo, thumbnailInfo: nil),
                                          properties: .init(deliveryStatus: .sending))),
             "SelectTimelineMessage<SelectMediaContent>"),
            (.file(FileRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: false, isEditable: false, canBeRepliedTo: true, sender: olga,
                                        content: .init(filename: "Меню.pdf", source: nil, fileSize: 2_400_000, thumbnailSource: nil, contentType: .pdf))),
             "SelectTimelineMessage<SelectFileContent>"),
            (.audio(AudioRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: false, isEditable: false, canBeRepliedTo: true, sender: olga,
                                          content: audio)),
             "SelectTimelineMessage<SelectFileContent>"),
            (.voice(VoiceMessageRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: false, isEditable: false, canBeRepliedTo: true, sender: olga,
                                                 content: audio)),
             "SelectTimelineMessage<SelectVoiceContent>"),
            (.readMarker(ReadMarkerRoomTimelineItem(id: .randomVirtual)),
             "SelectTimelineReadMarker"),
            (.encrypted(EncryptedRoomTimelineItem(id: .randomEvent, body: "", encryptionType: .unknown, timestamp: .mock, isOutgoing: false,
                                                  isEditable: false, canBeRepliedTo: false, sender: olga)),
             "SelectTimelineUndecryptableRow"),
            (.callNotification(CallNotificationRoomTimelineItem(id: .randomEvent, timestamp: .mock, sender: olga, isDM: false, isVoiceCall: false,
                                                                callState: .tombstoned(isDeclinedByMe: false, isDeclined: false))),
             "SelectTimelineSystemRow")
        ]
        let context = TimelineViewModel.mock.context
        
        for (type, expected) in expectations {
            let view = hook.view(for: RoomTimelineItemViewState(type: type, groupStyle: .single), original: AnyView(EmptyView()))
            let name = try viewName(in: view)
            #expect(name.hasPrefix(expected), "\(name) isn't \(expected)")
            // Drawing it must not crash either.
            _ = ImageRenderer(content: view.environment(\.timelineContext, context).environmentObject(context)).uiImage
        }
    }
    
    // MARK: - Helpers
    
    /// The type of the view the hook picked, inside the `SelectTimelineItem` around every item.
    private func viewName(in view: AnyView) throws -> String {
        let item = try unwrapped(view)
        let content = try #require(Mirror(reflecting: item).descendant("content") as? AnyView)
        return try String(describing: type(of: unwrapped(content)))
    }
    
    private func unwrapped(_ view: AnyView) throws -> Any {
        try #require(Mirror(reflecting: view).descendant("storage", "view"))
    }
}
