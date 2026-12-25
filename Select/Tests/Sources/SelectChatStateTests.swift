//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Foundation
import Testing

struct SelectChatStateTests {
    private let separator = SeparatorRoomTimelineItem(id: .randomVirtual, timestamp: .mock)
    private let message = TextRoomTimelineItem(id: .event(uniqueID: .init("1"), eventOrTransactionID: .eventID("$1")), timestamp: .mock, isOutgoing: true,
                                               isEditable: true, canBeRepliedTo: true, sender: .test, content: .init(body: "Ужин в 21:00"))
    
    @Test("The notice about the chat is over its first item, in a direct chat and in a group, once it's loaded to the start")
    func chatStart() {
        #expect(makeState([separator, message]).isSelectChatStart(separator.id))
        #expect(!makeState([separator, message]).isSelectChatStart(message.id))
        #expect(makeState([separator, message], isDM: false).isSelectChatStart(separator.id))
        #expect(!makeState([separator, message], backward: .idle).isSelectChatStart(separator.id))
    }
    
    @Test("A direct chat with only its creation in the timeline is empty until someone writes")
    func emptyChat() {
        let creation = StateRoomTimelineItem(id: .randomEvent, body: "", timestamp: .mock, isOutgoing: true, isEditable: false, canBeRepliedTo: false, sender: .test)
        
        #expect(makeState([separator, creation]).isSelectChatEmpty)
        #expect(!makeState([separator, creation, message]).isSelectChatEmpty)
        #expect(!makeState([separator, creation], backward: .idle).isSelectChatEmpty)
        #expect(!makeState([]).isSelectChatEmpty, "Still loading")
        #expect(!makeState([separator, creation], isDM: false).isSelectChatEmpty)
    }
    
    @Test("The other person of a direct chat is neither the user nor the bot")
    func partner() {
        var state = makeState([])
        state.ownUserID = "@me:select.test"
        #expect(state.selectPartnerID == nil)
        
        for userID in ["@me:select.test", "@select:select.test", "@anna:select.test"] {
            state.members[userID] = RoomMemberState(displayName: nil, avatarURL: nil, status: .init())
        }
        #expect(state.selectPartnerID == "@anna:select.test")
        
        state.isDM = false
        #expect(state.selectPartnerID == nil)
    }
    
    @Test("A notice replaces the composer when the user blocked the other person or can't write", arguments: [
        (true, true, false, SelectComposerRestriction?.none),
        (true, true, true, .blocked),
        (false, true, true, .blocked),
        (false, true, false, .directChat),
        (false, false, false, .group)
    ])
    func restriction(canSendMessage: Bool, isDM: Bool, isPartnerBlocked: Bool, expected: SelectComposerRestriction?) {
        #expect(SelectComposerRestriction(canSendMessage: canSendMessage, isDM: isDM, isPartnerBlocked: isPartnerBlocked) == expected)
    }
    
    @Test("The header above the composer shows the message being answered, in a voice message too")
    func replyHeader() {
        let reply = ComposerReply(eventID: "$1", replyDetails: .loaded(sender: .init(id: "@anna:select.test", displayName: "Анна"), eventID: "$1",
                                                                       eventContent: .message(.text(.init(body: "Ужин в 21:00")))), isThread: false)
        let content = SelectComposerHeaderContent(mode: reply.composerMode, voiceMessageReply: nil, in: makeState([]))
        
        #expect(content?.kind == .reply)
        #expect(content?.title == SL10n.screenSelectComposerReply("Анна"))
        #expect(content?.text == "Ужин в 21:00")
        #expect(SelectComposerHeaderContent(mode: .recordVoiceMessage(state: .init()), voiceMessageReply: reply, in: makeState([])) == content)
        
        let loading = SelectComposerHeaderContent(mode: .reply(eventID: "$1", replyDetails: .loading(eventID: "$1"), isThread: false),
                                                  voiceMessageReply: nil, in: makeState([]))
        #expect(loading?.title == SL10n.screenSelectReplyLoading)
        #expect(loading?.text == nil)
    }
    
    @Test("The header above the composer shows the original text of the message being edited")
    func editHeader() {
        let mode = ComposerMode.edit(originalEventOrTransactionID: .eventID("$1"), type: .default)
        let content = SelectComposerHeaderContent(mode: mode, voiceMessageReply: nil, in: makeState([separator, message]))
        
        #expect(content?.kind == .edit)
        #expect(content?.title == SL10n.screenSelectComposerEditing)
        #expect(content?.text == "Ужин в 21:00")
        #expect(SelectComposerHeaderContent(mode: mode, voiceMessageReply: nil, in: makeState([separator]))?.text == nil)
        #expect(SelectComposerHeaderContent(mode: .default, voiceMessageReply: nil, in: makeState([separator, message])) == nil)
    }
    
    @Test("The button of the header cancels the reply or the edit, and keeps the recorded voice message")
    func cancelHeader() {
        let reply = ComposerReply(eventID: "$1", replyDetails: .loading(eventID: "$1"), isThread: false)
        let recording = ComposerMode.recordVoiceMessage(state: .init())
        
        #expect(modeAfterCancelling(reply.composerMode) == .default)
        #expect(modeAfterCancelling(.edit(originalEventOrTransactionID: .eventID("$1"), type: .default)) == .default)
        #expect(modeAfterCancelling(recording, voiceMessageReply: reply) == recording)
    }
    
    @Test("A mention shows the nick without the server and the part of it already typed")
    func mention() {
        #expect(makeSuggestion("OL").selectNick == "@olga")
        #expect(makeSuggestion("OL").selectMatchLength == 3)
        #expect(makeSuggestion("").selectMatchLength == nil)
        #expect(makeSuggestion("ол").selectMatchLength == nil, "Found by the name, not the nick")
    }
    
    // MARK: - Helpers
    
    private func makeState(_ items: [RoomTimelineItemProtocol], isDM: Bool = true, backward: PaginationState = .endReached) -> TimelineViewState {
        var state = TimelineViewModel.mock.context.viewState
        state.isDM = isDM
        state.members = [:]
        state.timelineState.isLive = true
        state.timelineState.paginationState = .init(backward: backward, forward: .endReached)
        state.timelineState.itemsDictionary = [:]
        for item in items {
            state.timelineState.itemsDictionary[item.id.uniqueID] = RoomTimelineItemViewState(item: item, groupStyle: .single)
        }
        return state
    }
    
    private func modeAfterCancelling(_ mode: ComposerMode, voiceMessageReply: ComposerReply? = nil) -> ComposerMode {
        let viewModel = ComposerToolbarViewModel.mock(message: "Ужин в 21:00")
        viewModel.state.composerMode = mode
        viewModel.state.voiceMessageReply = voiceMessageReply
        guard let content = SelectComposerHeaderContent(mode: mode, voiceMessageReply: voiceMessageReply, in: makeState([message])) else {
            Issue.record("No header for \(mode)")
            return mode
        }
        
        viewModel.context.send(viewAction: content.cancelAction)
        
        #expect(viewModel.state.voiceMessageReply == nil)
        return viewModel.state.composerMode
    }
    
    private func makeSuggestion(_ text: String) -> SuggestionItem {
        SuggestionItem(suggestionType: .user(.init(id: "@olga:select.test", displayName: "Ольга", avatarURL: nil)), range: .init(), rawSuggestionText: text)
    }
}
