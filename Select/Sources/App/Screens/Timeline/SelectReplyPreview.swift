//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// What a quote shows of the message it replies to: the sender and a line of text, or the kind of an attachment sent without a caption.
struct SelectReplyPreview: Equatable {
    let sender: String
    /// The name over the sender's own messages, which gives the colour.
    let senderName: String
    let text: String
    
    /// `nil` until the message is loaded.
    init?(_ details: TimelineItemReplyDetails, in viewState: TimelineViewState) {
        guard case .loaded(let sender, _, let content) = details else { return nil }
        self.sender = sender.disambiguatedDisplayName ?? sender.id
        senderName = sender.displayName ?? sender.id
        text = switch content {
        case .message(let message): Self.text(of: message, in: viewState)
        case .poll(let question): question
        case .liveLocation: SL10n.screenSelectReplyLocation
        case .redacted: SL10n.screenSelectTimelineDeleted
        }
    }
    
    private static func text(of message: EventBasedMessageTimelineItemContentType, in viewState: TimelineViewState) -> String {
        func caption(_ caption: String?, _ formattedCaption: AttributedString?) -> String? {
            guard let caption, !caption.isBlank else { return nil }
            return viewState.buildMessagePreview(formattedBody: formattedCaption, plainBody: caption)
        }
        
        return switch message {
        case .text(let content): viewState.buildMessagePreview(formattedBody: content.formattedBody, plainBody: content.body)
        case .notice(let content): viewState.buildMessagePreview(formattedBody: content.formattedBody, plainBody: content.body)
        case .emote(let content): viewState.buildMessagePreview(formattedBody: content.formattedBody, plainBody: content.body)
        case .image(let content): caption(content.caption, content.formattedCaption) ?? SL10n.screenSelectReplyPhoto
        case .video(let content): caption(content.caption, content.formattedCaption) ?? SL10n.screenSelectReplyVideo
        case .gallery(let content): caption(content.caption, content.formattedCaption) ?? SL10n.screenSelectReplyAlbum
        case .file(let content): caption(content.caption, content.formattedCaption) ?? content.filename
        case .audio(let content): caption(content.caption, content.formattedCaption) ?? content.filename
        case .voice: SL10n.screenSelectReplyVoice
        case .location: SL10n.screenSelectReplyLocation
        }
    }
}
