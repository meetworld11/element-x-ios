//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

// MARK: - Previews

/// The Select timeline items through the hook, as the timeline shows them; the fallback bubble covers
/// unsupported, poll and location items (AC-C3).
struct SelectTimelineItems_Previews: PreviewProvider, TestablePreview {
    static let viewModel = TimelineViewModel.mock
    static let hook = SelectTimelineItemViewHook(runtime: SelectRuntime())
    static let olga = TimelineItemSender(id: "@olga:select.test", displayName: "Ольга Соколова")
    
    static var previews: some View {
        VStack(spacing: 0) {
            item(.separator(.init(id: .virtual(uniqueID: .init("separator")), timestamp: .mock)))
            item(.text(TextRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: false, isEditable: false, canBeRepliedTo: true,
                                            sender: olga, content: .init(body: "Ужин сегодня в 21:00, центр. Есть 3 места."))))
            item(.text(TextRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: true, isEditable: true, canBeRepliedTo: true,
                                            sender: .init(id: "@alice:select.test"), content: .init(body: "Пойду, запишите меня"))))
            item(text("Можно со мной ещё одного человека?", isOutgoing: true, status: .sending))
            item(text("Записываю всех, кто придёт, до 19:00.", isOutgoing: false), groupStyle: .first)
            item(text("Буду в 21:00", isOutgoing: false, reactions: [.init(accountOwnerID: "@alice:select.test", key: "👍", senders: [.init(id: "@alice:select.test", timestamp: .mock)])]), groupStyle: .last)
            item(.state(StateRoomTimelineItem(id: .randomEvent, body: "Ирина Белова вступила в группу", timestamp: .mock, isOutgoing: false,
                                              isEditable: false, canBeRepliedTo: false, sender: olga)))
        }
        .environment(\.timelineContext, viewModel.context)
        .environmentObject(viewModel.context)
        .background(Color.select.bgTimeline)
        .previewLayout(.fixed(width: 402, height: 1800))
        .previewDisplayName("Messages")
        
        VStack(spacing: 0) {
            item(.unsupported(UnsupportedRoomTimelineItem(id: .randomEvent, body: "", eventType: "m.custom", error: "",
                                                          timestamp: .mock, isOutgoing: false, isEditable: false, canBeRepliedTo: true, sender: olga)))
            item(.poll(PollRoomTimelineItem.mock(poll: .disclosed(createdByAccountOwner: false))))
            item(.location(LocationRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: true, isEditable: false, canBeRepliedTo: true,
                                                    sender: olga, content: .init(body: "Геолокация"))))
        }
        .environment(\.timelineContext, viewModel.context)
        .environmentObject(viewModel.context)
        .background(Color.select.bgTimeline)
        .previewLayout(.fixed(width: 402, height: 1200))
        .previewDisplayName("Fallback")
        
        item(.text(TextRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: true, isEditable: true, canBeRepliedTo: true,
                                        sender: .init(id: "@alice:select.test"), content: .init(body: "Пойду, запишите меня"),
                                        properties: .init(deliveryStatus: .sendingFailed(.unknown(reason: nil))))))
            .environment(\.timelineContext, viewModel.context)
            .environmentObject(viewModel.context)
            .background(Color.select.bgTimeline)
            .previewDisplayName("Not sent")
        
        VStack(spacing: 0) {
            item(image(isOutgoing: false))
            item(image(isOutgoing: true, caption: "Ужин в 21:00, центр"))
            item(video(status: .sending))
            item(video())
        }
        .environment(\.timelineContext, viewModel.context)
        .environmentObject(viewModel.context)
        .background(Color.select.bgTimeline)
        .previewLayout(.fixed(width: 402, height: 1500))
        .previewDisplayName("Media")
        
        VStack(spacing: 0) {
            item(image(isOutgoing: false))
            item(video())
            item(album((0..<3).map { .mockImage(index: $0) }))
        }
        .environment(\.timelineContext, viewModel.context)
        .environmentObject(viewModel.context)
        .environment(\.shouldAutomaticallyLoadImages, false)
        .background(Color.select.bgTimeline)
        .previewLayout(.fixed(width: 402, height: 1200))
        .previewDisplayName("Hidden media")
        
        VStack(spacing: 0) {
            item(file(isOutgoing: true))
            item(file(isOutgoing: false, caption: "Меню на март"))
            item(voice(isOutgoing: false))
            item(voice(isOutgoing: true))
        }
        .environment(\.timelineContext, viewModel.context)
        .environmentObject(viewModel.context)
        .background(Color.select.bgTimeline)
        .previewLayout(.fixed(width: 402, height: 1400))
        .previewDisplayName("Files and voice")
        
        VStack(spacing: 0) {
            item(.readMarker(ReadMarkerRoomTimelineItem(id: .randomVirtual)))
            item(events(count: 2))
            item(events(count: 12))
            item(call(.active(activeMembers: (0..<12).map { "@user\($0):select.test" }, isJoined: false, callStartTimestamp: nil)))
            item(call(.tombstoned(isDeclinedByMe: false, isDeclined: false)))
            item(undecryptable(.insecureDevice))
            item(undecryptable(.sentBeforeWeJoined))
            item(undecryptable(.unknown))
        }
        .environment(\.timelineContext, viewModel.context)
        .environmentObject(viewModel.context)
        .background(Color.select.bgTimeline)
        .previewLayout(.fixed(width: 402, height: 1000))
        .previewDisplayName("System rows")
        
        VStack(spacing: 0) {
            item(text("😅🔥", isOutgoing: true, shouldBoost: true))
            item(text("Первое: лосось на гриле с фенхелем.\n\nСтолик я бы взяла у окна, там тише.", isOutgoing: false))
            item(.text(focussed), groupStyle: .last)
        }
        .environment(\.timelineContext, focussedViewModel.context)
        .environmentObject(focussedViewModel.context)
        .background(Color.select.bgTimeline)
        .previewLayout(.fixed(width: 402, height: 1300))
        .previewDisplayName("Emoji, paragraphs and the focussed message")
        
        VStack(spacing: 0) {
            item(.text(formatted))
        }
        .environment(\.timelineContext, formattedChat.timeline.context)
        .environmentObject(formattedChat.timeline.context)
        .background(Color.select.bgTimeline)
        .snapshotPreferences(expect: formattedChat.timeline.context.$viewState.map { $0.members[olga.id]?.displayName != nil })
        .previewDisplayName("Formatted text and a mention")
        
        SelectMessageReaders(readers: ["@olga:select.test", "@igor:select.test", "@irina:select.test", "@anna:select.test", "@oleg:select.test"].map { .init(userID: $0, formattedTimestamp: nil) },
                             members: ["@olga:select.test": .init(displayName: "Ольга Соколова", avatarURL: .mockMXCUserAvatar, status: .init())],
                             mediaProvider: viewModel.context.mediaProvider) { }
            .padding(Spacing.s16)
            .background(Color.select.bgTimeline)
            .previewLayout(.sizeThatFits)
            .previewDisplayName("Readers")
        
        VStack(spacing: 0) {
            item(reply(isOutgoing: false, to: .loaded(sender: olga, eventID: "$dinner", eventContent: .message(.text(.init(body: "Ужин сегодня в 21:00, ресторан в центре"))))))
            item(reply(isOutgoing: true, to: .loaded(sender: olga, eventID: "$photo", eventContent: .message(.image(photo)))))
            item(reply(isOutgoing: false, to: .loading(eventID: "$loading")))
        }
        .environment(\.timelineContext, viewModel.context)
        .environmentObject(viewModel.context)
        .background(Color.select.bgTimeline)
        .previewLayout(.fixed(width: 402, height: 1800))
        .previewDisplayName("Replies")
        
        VStack(spacing: 0) {
            item(album((0..<4).map { .mockImage(index: $0) }))
            item(album((0..<12).map { $0 == 1 ? .mockVideo(index: $0) : .mockImage(index: $0) }, caption: "Ужин в 21:00, центр"))
            item(album([.mockImage(index: 0), .mockFile(index: 1, filename: "Меню_ужин_март.pdf")]))
        }
        .environment(\.timelineContext, viewModel.context)
        .environmentObject(viewModel.context)
        .background(Color.select.bgTimeline)
        .previewLayout(.fixed(width: 402, height: 1800))
        .previewDisplayName("Albums")
        
        // The timeline table gets the names asynchronously, too late for a snapshot of the whole screen.
        TypingIndicatorView(typingMembers: TypingMembersObservableObject(members: ["Анна Смирнова"]))
            .background(Color.select.bgTimeline)
            .previewLayout(.sizeThatFits)
            .previewDisplayName("Typing")
    }
    
    static let photo = ImageRoomTimelineItemContent(filename: "photo.jpg", imageInfo: .mockImage, thumbnailInfo: .mockThumbnail, contentType: .jpeg)
    
    static func text(_ body: String, isOutgoing: Bool, reactions: [AggregatedReaction] = [], status: TimelineItemDeliveryStatus? = nil,
                     shouldBoost: Bool = false) -> RoomTimelineItemType {
        .text(TextRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: isOutgoing, isEditable: isOutgoing, canBeRepliedTo: true,
                                   shouldBoost: shouldBoost, sender: isOutgoing ? .init(id: "@alice:select.test") : olga, content: .init(body: body),
                                   properties: .init(reactions: reactions, deliveryStatus: status)))
    }
    
    static let focussed = TextRoomTimelineItem(id: .event(uniqueID: .init("focussed"), eventOrTransactionID: .eventID("$focussed")), timestamp: .mock, isOutgoing: false,
                                               isEditable: false, canBeRepliedTo: true, sender: olga, content: .init(body: "Ужин сегодня в 21:00, центр"))
    
    /// The timeline after a tap on a quote of `focussed`.
    static let focussedViewModel = {
        let viewModel = TimelineViewModel.mock(timelineKind: .live)
        viewModel.state.timelineState.focussedEvent = .init(eventID: "$focussed", appearance: .hasAppeared)
        return viewModel
    }()
    
    /// As another client may send it.
    static let formatted = TextRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: false, isEditable: false, canBeRepliedTo: true, sender: .init(id: "@igor:select.test", displayName: "Игорь Лебедев"),
                                                content: .init(body: "", formattedBody: AttributedStringBuilder(mentionBuilder: MentionBuilder()).fromHTML("""
                                                <a href="https://matrix.to/#/@olga:select.test">Ольга</a>, <strong>ужин в 21:00</strong>, <em>центр</em>. \
                                                <del>Стол на 8</del> <u>Стол на 10</u>, код <code>BELYI-10</code>, <a href="https://belyi-most.ru">меню</a>
                                                """)))
    static let formattedChat = SelectRoomScreen_Previews.group([formatted])
    
    static func image(isOutgoing: Bool, caption: String? = nil) -> RoomTimelineItemType {
        .image(ImageRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: isOutgoing, isEditable: false, canBeRepliedTo: true, sender: olga,
                                     content: .init(filename: "photo.jpg", caption: caption, imageInfo: .mockImage, thumbnailInfo: .mockThumbnail, contentType: .jpeg)))
    }
    
    static func video(status: TimelineItemDeliveryStatus? = nil) -> RoomTimelineItemType {
        .video(VideoRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: true, isEditable: false, canBeRepliedTo: true, sender: olga,
                                     content: .init(filename: "video.mp4", videoInfo: .mockVideo, thumbnailInfo: .mockVideoThumbnail, contentType: .mpeg4Movie),
                                     properties: .init(deliveryStatus: status)))
    }
    
    static func file(isOutgoing: Bool, caption: String? = nil) -> RoomTimelineItemType {
        .file(FileRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: isOutgoing, isEditable: false, canBeRepliedTo: true, sender: olga,
                                   content: .init(filename: "Меню_ужин_март.pdf", caption: caption, source: nil, fileSize: 2_400_000, thumbnailSource: nil, contentType: .pdf)))
    }
    
    static func voice(isOutgoing: Bool) -> RoomTimelineItemType {
        .voice(VoiceMessageRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: isOutgoing, isEditable: false, canBeRepliedTo: true, sender: olga,
                                            content: .init(filename: "voice.ogg", duration: 14, waveform: .mockWaveform, source: nil, fileSize: nil, contentType: nil)))
    }
    
    static func events(count: Int) -> RoomTimelineItemType {
        .group(CollapsibleTimelineItem(items: (0..<count).map { index in
            StateRoomTimelineItem(id: .randomEvent, body: "Ирина Белова \(index + 1) вступила в группу", timestamp: .mock, isOutgoing: false,
                                  isEditable: false, canBeRepliedTo: false, sender: olga)
        }))
    }
    
    static func call(_ state: CallNotificationRoomTimelineItem.CallState) -> RoomTimelineItemType {
        .callNotification(CallNotificationRoomTimelineItem(id: .randomEvent, timestamp: .mock, sender: olga, isDM: false, isVoiceCall: false, callState: state))
    }
    
    static func undecryptable(_ cause: EncryptedRoomTimelineItem.UTDCause) -> RoomTimelineItemType {
        .encrypted(EncryptedRoomTimelineItem(id: .randomEvent, body: "", encryptionType: .megolmV1AesSha2(sessionID: "", cause: cause), timestamp: .mock,
                                             isOutgoing: false, isEditable: false, canBeRepliedTo: false, sender: olga))
    }
    
    static func reply(isOutgoing: Bool, to replyDetails: TimelineItemReplyDetails) -> RoomTimelineItemType {
        .text(TextRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: isOutgoing, isEditable: isOutgoing, canBeRepliedTo: true,
                                   sender: isOutgoing ? .init(id: "@alice:select.test") : olga, content: .init(body: "Буду в 21:00. Стол на шестерых можно?"),
                                   properties: .init(replyDetails: replyDetails)))
    }
    
    static func album(_ items: [GalleryItem], caption: String? = nil) -> RoomTimelineItemType {
        .gallery(GalleryRoomTimelineItem(id: .randomEvent, timestamp: .mock, isOutgoing: false, isEditable: false, canBeRepliedTo: true, sender: olga,
                                         content: .init(body: "", caption: caption, items: items)))
    }
    
    static func item(_ type: RoomTimelineItemType, groupStyle: TimelineGroupStyle = .single) -> some View {
        hook.view(for: RoomTimelineItemViewState(type: type, groupStyle: groupStyle), original: AnyView(EmptyView()))
    }
}
