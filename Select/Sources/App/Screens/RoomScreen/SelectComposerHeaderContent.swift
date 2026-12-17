//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// The message the user answers or edits, shown above the composer.
struct SelectComposerHeaderContent: Equatable {
    enum Kind { case reply, edit }
    
    let kind: Kind
    let title: String
    /// `nil` until the message has loaded, and for an edited message that isn't in the timeline anymore.
    let text: String?
    
    /// `nil` when the user writes a new message. A voice message keeps what it answers in `voiceMessageReply`.
    init?(mode: ComposerMode, voiceMessageReply: ComposerReply?, in viewState: TimelineViewState) {
        if let reply = mode.reply ?? voiceMessageReply {
            kind = .reply
            let preview = SelectReplyPreview(reply.replyDetails, in: viewState)
            title = preview.map { SL10n.screenSelectComposerReply($0.sender) } ?? SL10n.screenSelectReplyLoading
            text = preview?.text
        } else if case .edit(let itemID, let type) = mode {
            kind = .edit
            title = switch type {
            case .default: SL10n.screenSelectComposerEditing
            case .addCaption: SL10n.screenSelectComposerAddingCaption
            case .editCaption: SL10n.screenSelectComposerEditingCaption
            }
            text = Self.text(of: itemID, in: viewState)
        } else {
            return nil
        }
    }
    
    var cancelAction: ComposerToolbarViewAction {
        switch kind {
        case .reply: .cancelReply
        case .edit: .cancelEdit
        }
    }
    
    private static func text(of itemID: TimelineItemIdentifier.EventOrTransactionID, in viewState: TimelineViewState) -> String? {
        guard let itemState = viewState.timelineState.itemViewStates.last(where: { $0.identifier.eventOrTransactionID == itemID }),
              let message = message(of: itemState.type) else { return nil }
        return SelectReplyPreview(.loaded(sender: message.sender, eventID: "", eventContent: .message(message.contentType)), in: viewState)?.text
    }
    
    private static func message(of type: RoomTimelineItemType) -> EventBasedMessageTimelineItemProtocol? {
        switch type {
        case .text(let item as EventBasedMessageTimelineItemProtocol),
             .notice(let item as EventBasedMessageTimelineItemProtocol),
             .emote(let item as EventBasedMessageTimelineItemProtocol),
             .image(let item as EventBasedMessageTimelineItemProtocol),
             .video(let item as EventBasedMessageTimelineItemProtocol),
             .audio(let item as EventBasedMessageTimelineItemProtocol),
             .file(let item as EventBasedMessageTimelineItemProtocol),
             .gallery(let item as EventBasedMessageTimelineItemProtocol):
            item
        default:
            nil
        }
    }
}
