//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import MatrixRustSDK
import SwiftUI

// MARK: - Previews

/// The chat in the states of the Figma frames, with their people, texts and times.
///
/// The header, the timeline and the composer run on the upstream view models with mocks, and the timeline items are drawn
/// through the same hooks as in the app. Menus and sheets aren't part of a snapshot.
struct SelectRoomScreen_Previews: PreviewProvider, TestablePreview {
    /// The view models of a chat, kept for as long as the preview.
    struct Chat {
        let room: RoomScreenViewModel
        let timeline: TimelineViewModel
        let composer: ComposerToolbarViewModel
        var model: SelectRoomModel?
        var isAttaching = false
    }
    
    static let runtime = {
        let runtime = SelectRuntime()
        // The timeline cells look the hook up globally; in the app `SelectHooks` registers it.
        TimelineItemViewHooks.register(SelectTimelineItemViewHook(runtime: runtime))
        runtime.cityNames = ["moscow": "Москва"]
        return runtime
    }()
    
    static let ongoingCall = group(groupItems, hasOngoingCall: true)
    static let groupChat = group(groupItems)
    static let openGroup = group(groupItems, kind: .open)
    static let knockRequests = group(groupItems, knockRequestCount: 3)
    static let groupReadOnly = group(groupItems, canSendMessage: false)
    static let directChat = direct(directItems)
    static let directReadOnly = direct(directItems, canSendMessage: false)
    static let directBlocked = direct(directItems, isBlocked: true)
    static let attachments = {
        var chat = direct(directItems)
        chat.isAttaching = true
        return chat
    }()
    
    static let directNew = direct([today, CollapsibleTimelineItem(items: directCreationItems)])
    static let systemRows = group([today] + stateItems + [activeCall, endedCall, undecryptable, waitingForKey])
    static let systemRowsCollapsed = group([today, CollapsibleTimelineItem(items: manyStateItems), endedCall, undecryptable])
    static let composerText = direct(directItems, composer: .mock(message: "Давай в 21:00, центр"))
    static let composerReply = direct(directItems, composer: composer(message: "Давай в 21:00", mode: replyMode))
    static let composerEdit = direct(editedItems, composer: composer(message: "Ужин в 21:00", mode: editMode))
    static let mention = group([today, text("Пойду, запишите меня", from: me, at: time(12, 44), properties: groupRead)], powerLevels: mentionPowerLevels, composer: mentionComposer)
    static let voiceRecording = direct(directItems, composer: composer(mode: .recordVoiceMessage(state: recorderState)))
    static let voiceDraft = direct(directItems, composer: composer(mode: .previewVoiceMessage(state: voiceDraftState, waveform: .data(voiceDraftWaveform), isUploading: false)))
    static let sendStatuses = group(sendStatusItems)
    static let newMessages = direct(newMessagesItems)
    static let keysChanged = direct(directItems, hasNewKeys: true)
    static let photos = direct(photoItems)
    static let filesAndVoice = direct(fileItems)
    static let replyAndReactions = group(replyItems, powerLevels: [:])
    static let longAndUnknown = direct(longItems)
    static let messageMenu = group(menuItems, powerLevels: [:])
    
    static var previews: some View {
        screen(ongoingCall)
        
        screen(groupChat)
            .previewDisplayName("Group")
        
        screen(openGroup)
            .previewDisplayName("Open group")
        
        screen(knockRequests)
            .snapshotPreferences(expect: knockRequests.room.context.$viewState.map(\.shouldSeeKnockRequests))
            .previewDisplayName("Knock requests")
        
        screen(groupReadOnly)
            .previewDisplayName("Group read-only")
        
        screen(directChat)
            .previewDisplayName("Direct")
        
        screen(directReadOnly)
            .previewDisplayName("Direct read-only")
        
        screen(directBlocked)
            .previewDisplayName("Direct blocked")
        
        screen(attachments)
            .previewDisplayName("Attachments")
        
        screen(directNew)
            .previewDisplayName("Direct new")
        
        screen(systemRows)
            .previewDisplayName("System rows")
        
        screen(systemRowsCollapsed)
            .previewDisplayName("System rows collapsed")
        
        screen(composerText)
            .previewDisplayName("Composer text")
        
        screen(composerReply)
            .previewDisplayName("Composer reply")
        
        screen(composerEdit)
            .previewDisplayName("Composer edit")
        
        screen(mention)
            .previewDisplayName("Mention")
        
        screen(voiceRecording)
            .snapshotPreferences(expect: recorderState.$waveformSamples.map { $0.count == recordedSampleCount }, perceptualPrecision: 1)
            .previewDisplayName("Voice recording")
        
        screen(voiceDraft)
            .previewDisplayName("Voice draft")
        
        screen(sendStatuses)
            .previewLayout(.fixed(width: 402, height: 940))
            .previewDisplayName("Send statuses")
        
        screen(newMessages)
            .previewLayout(.fixed(width: 402, height: 995))
            .previewDisplayName("New messages")
        
        screen(keysChanged)
            .snapshotPreferences(expect: keysChanged.room.context.$viewState.map { $0.footerDetails != nil })
            .previewDisplayName("Keys changed")
        
        screen(photos)
            .previewLayout(.fixed(width: 402, height: 1338))
            .previewDisplayName("Photos")
        
        screen(filesAndVoice)
            .previewLayout(.fixed(width: 402, height: 911))
            .previewDisplayName("Files and voice")
        
        screen(replyAndReactions)
            .previewDisplayName("Reply and reactions")
        
        screen(longAndUnknown)
            .previewLayout(.fixed(width: 402, height: 1125))
            .previewDisplayName("Long and unknown")
        
        screen(messageMenu)
            .previewDisplayName("Message menu")
    }
    
    static func screen(_ chat: Chat) -> some View {
        NavigationStack {
            SelectRoomScreen(context: chat.room.context,
                             timelineContext: chat.timeline.context,
                             composerContext: chat.composer.context,
                             runtime: runtime,
                             model: chat.model,
                             isAttaching: chat.isAttaching)
        }
    }
    
    // MARK: Chats
    
    /// «Ужины в центре»: Ольга is the admin and Игорь a moderator, unless `powerLevels` say otherwise.
    static func group(_ items: [RoomTimelineItemProtocol],
                      kind: SelectGroupKind = .closed,
                      powerLevels: [String: Int64] = [olga.id: 100, igor.id: 50],
                      hasOngoingCall: Bool = false,
                      knockRequestCount: Int = 0,
                      canSendMessage: Bool = true,
                      composer: ComposerToolbarViewModel = .mock()) -> Chat {
        let roomID = UUID().uuidString
        runtime.knownGroups[roomID] = SelectGroupSummary(groupID: roomID, roomID: roomID, kind: kind, name: "Ужины в центре",
                                                         cityID: "moscow", memberCount: 1548, myStatus: .joined)
        let room = JoinedRoomProxyMock(.init(id: roomID,
                                             name: "Ужины в центре",
                                             avatarURL: .mockMXCAvatar,
                                             hasOngoingCall: hasOngoingCall,
                                             members: [olga, igor, irina, ekaterina, me].map(member),
                                             knockRequestsState: .loaded((0..<knockRequestCount).map { index in
                                                 KnockRequestProxyMock(.init(eventID: "$knock\(index)", userID: "@knock\(index):select.test"))
                                             }),
                                             ownUserID: me.id,
                                             joinRule: kind == .closed ? .knock : .public,
                                             powerLevelsConfiguration: .init(canUserSendMessage: canSendMessage)))
        (room.infoPublisher.value.powerLevels as? RoomPowerLevelsProxyMock)?.userPowerLevels = powerLevels
        var chat = chat(in: room, items: items, composer: composer)
        chat.model = SelectRoomModel(roomID: roomID, runtime: runtime, callParticipantCount: hasOngoingCall ? 12 : 0)
        return chat
    }
    
    /// The direct chat with Анна.
    static func direct(_ items: [RoomTimelineItemProtocol], canSendMessage: Bool = true, hasNewKeys: Bool = false, isBlocked: Bool = false, composer: ComposerToolbarViewModel = .mock()) -> Chat {
        let room = JoinedRoomProxyMock(.init(name: anna.displayName,
                                             isDirect: true,
                                             hasOngoingCall: false,
                                             members: [anna, me].map(member),
                                             ownUserID: me.id,
                                             powerLevelsConfiguration: .init(canUserSendMessage: canSendMessage)))
        if hasNewKeys {
            room.identityStatusChangesPublisher = CurrentValueSubject([IdentityStatusChange(userId: anna.id, changedTo: .pinViolation)]).asCurrentValuePublisher()
        }
        var chat = chat(in: room, items: items, composer: composer)
        chat.model = SelectRoomModel(roomID: room.id, runtime: runtime, blockedUsers: BlockedUsers(userIDsPublisher: .init(isBlocked ? [anna.id] : [])))
        return chat
    }
    
    struct BlockedUsers: SelectBlockedUsersProtocol {
        let userIDsPublisher: CurrentValuePublisher<[String]?, Never>
        
        func unblock(_ userID: String) async -> Bool {
            true
        }
    }
    
    static func chat(in room: JoinedRoomProxyMock, items: [RoomTimelineItemProtocol], composer: ComposerToolbarViewModel) -> Chat {
        let clientProxy = ClientProxyMock(.init(userID: me.id))
        let userSession = UserSessionMock(.init(clientProxy: clientProxy, userHooks: SelectUserSessionHook(runtime: runtime).makeUserHooks(for: clientProxy)))
        let mediaPlayerProvider = MediaPlayerProviderMock()
        mediaPlayerProvider.playerStateForClosure = { id in
            guard case .timelineItemIdentifier(playedVoiceMessageID) = id else { return nil }
            return playedVoiceMessageState
        }
        let timeline = TimelineViewModel(roomProxy: room,
                                         timelineController: TimelineControllerMock(.init(timelineItems: items)),
                                         userSession: userSession,
                                         mediaPlayerProvider: mediaPlayerProvider,
                                         userIndicatorController: UserIndicatorControllerMock(),
                                         appMediator: AppMediatorMock(.init()),
                                         analyticsService: AnalyticsServiceMock(.init()),
                                         emojiProvider: EmojiProvider(userSettings: .mock()),
                                         linkMetadataProvider: LinkMetadataProvider(),
                                         timelineControllerFactory: TimelineControllerFactoryMock(.init()))
        return Chat(room: .mock(roomProxyMock: room, userSession: userSession), timeline: timeline, composer: composer)
    }
    
    static func member(_ sender: TimelineItemSender) -> RoomMemberProxyMock {
        let member = RoomMemberProxyMock(with: .init(userID: sender.id, displayName: sender.displayName, membership: .join))
        member.disambiguatedDisplayName = sender.displayName // The mock treats every name as ambiguous.
        return member
    }
    
    // MARK: Composer
    
    static func composer(message: String = "", mode: ComposerMode) -> ComposerToolbarViewModel {
        let composer = ComposerToolbarViewModel.mock(message: message)
        composer.state.composerMode = mode
        return composer
    }
    
    static let replyMode = ComposerMode.reply(eventID: "$dinner", replyDetails: reply(to: "Ужин сегодня в 21:00", from: anna), isThread: false)
    static let editMode = ComposerMode.edit(originalEventOrTransactionID: .eventID("$dinner"), type: .default)
    
    /// The nicks mix the alphabets as in the frame, so that the typed «@ол» matches them.
    static let mentionPowerLevels: [String: Int64] = ["@ольга_sokolova:select.test": 100, "@олeg_titov:select.test": 50]
    static let mentionComposer = {
        let composer = ComposerToolbarViewModel.mock(message: "Кто идёт, @ол")
        composer.state.suggestions = [("@ольга_sokolova:select.test", "Ольга Соколова"),
                                      ("@олesya_gromova:select.test", "Олеся Громова"),
                                      ("@олeg_titov:select.test", "Олег Титов")].map { userID, name in
            SuggestionItem(suggestionType: .user(.init(id: userID, displayName: name, avatarURL: nil)), range: .init(), rawSuggestionText: "ол")
        }
        return composer
    }()
    
    static let recordedSampleCount = 300
    /// Goes away after `recordedSampleCount` samples, so the waveform doesn't depend on when the snapshot is taken.
    static var recorder: AudioRecorderMock?
    static let recorderState = {
        let recorder = AudioRecorderMock()
        recorder.underlyingActions = Empty().eraseToAnyPublisher()
        recorder.underlyingCurrentTime = 7
        recorder.underlyingIsRecording = true
        let powers: [Float] = [0.2, 0.3, 0.8, 0.2, 0.5, 0.9, 0.7, 0.4, 0.6]
        var sampleCount = 0
        recorder.averagePowerClosure = {
            sampleCount += 1
            if sampleCount == recordedSampleCount {
                Self.recorder = nil
            }
            return powers[sampleCount % powers.count]
        }
        Self.recorder = recorder
        let state = AudioRecorderState()
        state.attachAudioRecorder(recorder)
        return state
    }()
    
    static let voiceDraftWaveform: [Float] = (0..<600).map { [0.2, 0.3, 0.8, 0.2, 0.5, 0.9, 0.7, 0.4, 0.6][$0 / 12 % 9] }
    static let voiceDraftState = AudioPlayerState(id: .recorderPreview, title: L10n.commonVoiceMessage, duration: 7)
    
    // MARK: People
    
    static let me = TimelineItemSender(id: "@alice:select.test", displayName: "Алиса")
    static let anna = TimelineItemSender(id: "@anna:select.test", displayName: "Анна Смирнова")
    static let olga = TimelineItemSender(id: "@olga:select.test", displayName: "Ольга Соколова")
    static let igor = TimelineItemSender(id: "@igor:select.test", displayName: "Игорь Лебедев")
    static let irina = TimelineItemSender(id: "@irina:select.test", displayName: "Ирина Белова")
    static let ekaterina = TimelineItemSender(id: "@ekaterina:select.test", displayName: "Екатерина Соколова")
    
    // MARK: Timelines
    
    /// The only date that isn't fixed: today's is always shown as «Сегодня».
    static let today = SeparatorRoomTimelineItem(id: .randomVirtual, timestamp: .now)
    
    static let groupItems: [RoomTimelineItemProtocol] = [
        today,
        text("Ужин сегодня в 21:00, центр. Ресторан на Тверской, стол на 8, есть 3 места.", from: olga, at: time(12, 38)),
        text("Записываю, стол на шестерых можно?", from: igor, at: time(12, 40)),
        text("Пойду, запишите меня", from: me, at: time(12, 44), properties: groupRead)
    ]
    
    static let directItems: [RoomTimelineItemProtocol] = [
        today,
        text("Привет! Ты в пятницу на ужине в центре?", from: anna, at: time(12, 2)),
        text("Да, записалась. Ужин сегодня в 21:00 — успеешь?", from: me, at: time(12, 5), properties: read),
        text("Адрес уточню: Тверская, 12, вход со двора.", from: me, at: time(12, 6), properties: .init(isEdited: true, orderedReadReceipts: read.orderedReadReceipts)),
        text("Успею, если такси быстрое. Пришли ссылку на бронь", from: anna, at: time(12, 41))
    ]
    
    static let editedItems: [RoomTimelineItemProtocol] = [
        today,
        text("Привет! Ты в пятницу на ужине в центре?", from: anna, at: time(12, 2)),
        text("Да, записалась. Ужин сегодня в 21:00 — успеешь?", from: me, at: time(12, 5), properties: read),
        text("Успею, если такси быстрое. Пришли ссылку на бронь", from: anna, at: time(12, 41)),
        // Not in the frame, though it's the message being edited there.
        text("Ужин в 21:00", id: .event(uniqueID: .init("dinner"), eventOrTransactionID: .eventID("$dinner")), from: me, at: time(12, 43), properties: read)
    ]
    
    static let newMessagesItems: [RoomTimelineItemProtocol] = directItems.dropLast() + [
        ReadMarkerRoomTimelineItem(id: .randomVirtual),
        text("Успею, если такси быстрое. Пришли ссылку на бронь", from: anna, at: time(12, 41)),
        text("И захвати зонт, обещают дождь", from: anna, at: time(12, 43)),
        text("Я уже выхожу", from: anna, at: time(12, 44))
    ]
    
    /// What the SDK puts into a direct chat just created; the app folds it into one row.
    static let directCreationItems = [
        state(L10n.stateEventRoomCreatedByYou, by: me),
        state(L10n.commonEncryptionEnabled, by: me),
        state(L10n.stateEventRoomInviteByYou(anna.displayName ?? ""), by: me),
        state(L10n.stateEventRoomInviteAccepted(anna.displayName ?? ""), by: anna)
    ]
    
    /// The state events of the frame with the texts `RoomStateEventStringBuilder` gives them.
    static let stateItems = [
        state(L10n.stateEventRoomJoin(irina.displayName ?? ""), by: irina),
        state(L10n.stateEventRoomLeave(anna.displayName ?? ""), by: anna),
        state(L10n.stateEventRoomRemove(olga.displayName ?? "", "Олег Митрофанов"), by: olga),
        state(L10n.stateEventRoomNameChanged(olga.displayName ?? "", "Ужины в центре"), by: olga),
        state(L10n.stateEventRoomAvatarChanged(olga.displayName ?? ""), by: olga)
    ]
    
    static let endedCall = CallNotificationRoomTimelineItem(id: .randomEvent, timestamp: time(12, 30), sender: olga, isDM: false, isVoiceCall: false,
                                                            callState: .tombstoned(isDeclinedByMe: false, isDeclined: false))
    
    static let activeCall = CallNotificationRoomTimelineItem(id: .randomEvent, timestamp: time(12, 20), sender: olga, isDM: false, isVoiceCall: false,
                                                             callState: .active(activeMembers: (1...12).map { "@member\($0):select.test" }, isJoined: false, callStartTimestamp: nil))
    
    /// More than the timeline shows in a row, so they collapse.
    static let manyStateItems = stateItems + (1...5).map { state(L10n.stateEventRoomJoin("Участница \($0)"), by: irina) }
    
    static let undecryptable = EncryptedRoomTimelineItem(id: .randomEvent, body: "", encryptionType: .megolmV1AesSha2(sessionID: "", cause: .insecureDevice),
                                                         timestamp: time(12, 38), isOutgoing: false, isEditable: false, canBeRepliedTo: false, sender: igor)
    
    static let waitingForKey = EncryptedRoomTimelineItem(id: .randomEvent, body: "", encryptionType: .unknown, timestamp: time(12, 38), isOutgoing: false,
                                                         isEditable: false, canBeRepliedTo: false, sender: igor)
    
    static let sendStatusItems: [RoomTimelineItemProtocol] = [
        today,
        text("Ужин сегодня в 21:00, центр. Ресторан на Тверской, стол на 8, есть 3 места.", from: olga, at: time(12, 38)),
        text("Записываю, стол на шестерых можно?", from: igor, at: time(12, 40)),
        text("Можно со мной ещё одного человека?", from: me, at: time(12, 46), properties: .init(deliveryStatus: .sendingFailed(.unknown(reason: nil)))),
        text("Приду к 21:00, спасибо!", from: me, at: time(12, 47), properties: .init(deliveryStatus: .sending)),
        text("Пойду, запишите меня", from: me, at: time(12, 48),
             properties: .init(orderedReadReceipts: [olga, igor, irina, ekaterina].map { ReadReceipt(userID: $0.id, formattedTimestamp: nil) }))
    ]
    
    static let photoItems: [RoomTimelineItemProtocol] = [
        today,
        ImageRoomTimelineItem(id: .randomEvent, timestamp: time(12, 18), isOutgoing: false, isEditable: false, canBeRepliedTo: true, sender: anna,
                              content: .init(filename: "photo.jpg", imageInfo: .mockImage, thumbnailInfo: .mockThumbnail, contentType: .jpeg)),
        GalleryRoomTimelineItem(id: .randomEvent, timestamp: time(12, 31), isOutgoing: true, isEditable: false, canBeRepliedTo: true, sender: me,
                                content: .init(body: "Фото", items: (0..<3).map { .mockImage(index: $0) }), properties: read),
        ImageRoomTimelineItem(id: .randomEvent, timestamp: time(12, 33), isOutgoing: true, isEditable: false, canBeRepliedTo: true, sender: me,
                              content: .init(filename: "photo.jpg", caption: "Ужин в 21:00, центр", imageInfo: .mockImage, thumbnailInfo: .mockThumbnail, contentType: .jpeg),
                              properties: read),
        VideoRoomTimelineItem(id: .randomEvent, timestamp: time(12, 40), isOutgoing: true, isEditable: false, canBeRepliedTo: true, sender: me,
                              content: .init(filename: "video.mp4", videoInfo: .mockVideo, thumbnailInfo: .mockVideoThumbnail, contentType: .mpeg4Movie),
                              properties: .init(deliveryStatus: .sending)),
        text("Отлично, жду у входа со двора", from: anna, at: time(12, 41))
    ]
    
    static let playedVoiceMessageID = TimelineItemIdentifier.randomEvent
    static let playedVoiceMessageState = AudioPlayerState(id: .timelineItemIdentifier(playedVoiceMessageID),
                                                          title: L10n.commonVoiceMessage,
                                                          duration: 14,
                                                          waveform: .mockWaveform,
                                                          progress: 6 / 14)
    
    static let fileItems: [RoomTimelineItemProtocol] = [
        today,
        text("Вот меню на март, выбери, что готовим на ужин", from: anna, at: time(12, 18)),
        file("Меню_ужин_март.pdf", from: me, at: time(12, 20), properties: read),
        file("Меню_ужин_март.pdf", from: anna, at: time(12, 21)),
        voice(duration: 14, from: anna, at: time(12, 24)),
        voice(id: playedVoiceMessageID, duration: 14, from: anna, at: time(12, 25)),
        voice(duration: 9, from: me, at: time(12, 31), properties: read)
    ]
    
    static let replyItems: [RoomTimelineItemProtocol] = [
        today,
        text("Буду в 21:00. Стол на шестерых можно?", from: igor, at: time(12, 40),
             properties: .init(replyDetails: reply(to: "Ужин сегодня в 21:00, ресторан в центре", from: ekaterina),
                               reactions: [reaction("👍", from: [olga, irina, anna, ekaterina]), reaction("😍", from: [me, olga]), reaction("😂", from: [irina])])),
        text("Ресторан на Тверской, стол на 8, есть 3 места.", from: me, at: time(12, 44),
             properties: .init(reactions: [reaction("🔥", from: [olga, igor, irina]), reaction("👍", from: [olga, igor])],
                               orderedReadReceipts: groupRead.orderedReadReceipts))
    ]
    
    static let longItems: [RoomTimelineItemProtocol] = [
        today,
        text("Успею, если такси быстрое. Пришли ссылку на бронь", from: anna, at: time(12, 41)),
        link("https://belyi-most.ru", after: "Меню на вечер: ", from: me, at: time(12, 44), properties: read),
        text("😅🔥", from: me, at: time(12, 52), shouldBoost: true),
        text("""
        Ну вот, я посмотрела меню.
        
        Первое: лосось на гриле с фенхелем. Второе: утка с вишней и картофельным пюре. Десерт меняется каждую неделю, в эту пятницу — груши в карамели.
        
        Столик я бы взяла у окна, там тише. Если успеешь к 21:00, закажем сразу вино, чтобы не ждать.
        
        Напиши, какой столик тебе ближе, и я подтвержу бронь.
        """, from: anna, at: time(13, 5)),
        UnsupportedRoomTimelineItem(id: .randomEvent, body: "", eventType: "m.custom", error: "", timestamp: time(13, 7), isOutgoing: false, isEditable: false,
                                    canBeRepliedTo: true, sender: anna)
    ]
    
    static let menuItems: [RoomTimelineItemProtocol] = [
        today,
        text("Записываю всех, кто придёт, до 19:00.", from: olga, at: time(12, 38)),
        text("Ужин сегодня в 21:00, ресторан в центре", from: irina, at: time(12, 41))
    ]
    
    // MARK: Items
    
    /// A time of a fixed day.
    static func time(_ hour: Int, _ minute: Int) -> Date {
        DateComponents(calendar: .current, year: 2026, month: 3, day: 13, hour: hour, minute: minute).date ?? .mock
    }
    
    /// Someone has read the message: the check marks of one's own.
    static let read = RoomTimelineItemProperties(orderedReadReceipts: [.init(userID: anna.id, formattedTimestamp: nil)])
    /// Анна isn't in the group.
    static let groupRead = RoomTimelineItemProperties(orderedReadReceipts: [.init(userID: olga.id, formattedTimestamp: nil)])
    
    static func reply(to body: String, from sender: TimelineItemSender) -> TimelineItemReplyDetails {
        .loaded(sender: sender, eventID: "$dinner", eventContent: .message(.text(.init(body: body))))
    }
    
    static func reaction(_ key: String, from senders: [TimelineItemSender]) -> AggregatedReaction {
        AggregatedReaction(accountOwnerID: me.id, key: key, senders: senders.map { ReactionSender(id: $0.id, timestamp: .mock) })
    }
    
    static func text(_ body: String, id: TimelineItemIdentifier = .randomEvent, from sender: TimelineItemSender, at timestamp: Date, shouldBoost: Bool = false,
                     properties: RoomTimelineItemProperties = .init()) -> TextRoomTimelineItem {
        TextRoomTimelineItem(id: id, timestamp: timestamp, isOutgoing: sender == me, isEditable: sender == me, canBeRepliedTo: true,
                             shouldBoost: shouldBoost, sender: sender, content: .init(body: body), properties: properties)
    }
    
    static func link(_ url: String, after text: String, from sender: TimelineItemSender, at timestamp: Date, properties: RoomTimelineItemProperties = .init()) -> TextRoomTimelineItem {
        var link = AttributedString(url)
        link.link = URL(string: url)
        return TextRoomTimelineItem(id: .randomEvent, timestamp: timestamp, isOutgoing: sender == me, isEditable: sender == me, canBeRepliedTo: true,
                                    sender: sender, content: .init(body: text + url, formattedBody: AttributedString(text) + link), properties: properties)
    }
    
    static func state(_ body: String, by sender: TimelineItemSender) -> StateRoomTimelineItem {
        StateRoomTimelineItem(id: .randomEvent, body: body, timestamp: time(12, 0), isOutgoing: sender == me, isEditable: false, canBeRepliedTo: false, sender: sender)
    }
    
    static func file(_ filename: String, from sender: TimelineItemSender, at timestamp: Date, properties: RoomTimelineItemProperties = .init()) -> FileRoomTimelineItem {
        FileRoomTimelineItem(id: .randomEvent, timestamp: timestamp, isOutgoing: sender == me, isEditable: false, canBeRepliedTo: true, sender: sender,
                             content: .init(filename: filename, source: try? .init(url: .mockMXCFile, mimeType: nil), fileSize: 2_400_000, thumbnailSource: nil, contentType: .pdf),
                             properties: properties)
    }
    
    static func voice(id: TimelineItemIdentifier = .randomEvent, duration: TimeInterval, from sender: TimelineItemSender, at timestamp: Date,
                      properties: RoomTimelineItemProperties = .init()) -> VoiceMessageRoomTimelineItem {
        VoiceMessageRoomTimelineItem(id: id, timestamp: timestamp, isOutgoing: sender == me, isEditable: false, canBeRepliedTo: true, sender: sender,
                                     content: .init(filename: "voice.ogg", duration: duration, waveform: .mockWaveform,
                                                    source: try? .init(url: .mockMXCAudio, mimeType: nil), fileSize: nil, contentType: nil),
                                     properties: properties)
    }
}
