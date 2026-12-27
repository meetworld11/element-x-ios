//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Draws the timeline in the Select style (Figma «Группа (чат)», «Личный чат», «Группа: системные строки»).
///
/// Messages get the Select bubble; dates, events, calls and undecryptable messages the system rows; every type Select
/// doesn't draw yet the fallback bubble. The indicator of an older page and the start of a group stay upstream's, themed by
/// `SelectTheme`.
struct SelectTimelineItemViewHook: TimelineItemViewHookProtocol {
    let runtime: SelectRuntime
    
    func view(for viewState: RoomTimelineItemViewState, original: AnyView) -> AnyView {
        AnyView(SelectTimelineItem(id: viewState.identifier) { item(for: viewState, original: original) })
    }
    
    @MainActor private func item(for viewState: RoomTimelineItemViewState, original: AnyView) -> AnyView {
        switch viewState.type {
        case .text(let item):
            // A quote needs the bubble.
            let isEmoji = item.shouldBoost && item.properties.replyDetails == nil
            return message(item, viewState, style: isEmoji ? .emoji : .bubble) {
                SelectMessageBody(text: item.content.formattedBody ?? AttributedString(item.body))
            }
        case .notice(let item):
            return message(item, viewState) {
                SelectMessageBody(text: item.content.formattedBody ?? AttributedString(item.body))
            }
        case .emote(let item):
            return message(item, viewState) {
                SelectMessageBody(text: item.content.formattedBody ?? AttributedString(item.body)).italic()
            }
        case .redacted(let item):
            return message(item, viewState) {
                SelectTextWithTime(text: Text(SL10n.screenSelectTimelineDeleted).italic())
                    .foregroundStyle(item.isOutgoing ? .select.bubbleOwnSecondary : .select.textSecondary)
            }
        case .image(let item):
            return media(SelectMedia(item), of: item, viewState)
        case .video(let item):
            return media(SelectMedia(item), of: item, viewState)
        case .gallery(let item):
            return message(item, viewState, style: galleryStyle(item)) { SelectGalleryContent(item: item) }
        case .file(let item):
            return message(item, viewState, style: .file) { SelectFileContent(file: SelectFile(item), isOutgoing: item.isOutgoing) }
        case .audio(let item):
            return message(item, viewState, style: .file) { SelectFileContent(file: SelectFile(item), isOutgoing: item.isOutgoing) }
        case .voice(let item):
            return message(item, viewState, style: .voice) { SelectVoiceContent(item: item) }
        case .unsupported(let item as EventBasedTimelineItemProtocol),
             .poll(let item as EventBasedTimelineItemProtocol),
             .location(let item as EventBasedTimelineItemProtocol),
             .liveLocation(let item as EventBasedTimelineItemProtocol),
             .sticker(let item as EventBasedTimelineItemProtocol):
            return message(item, viewState, style: .unsupported) { SelectTimelineFallbackContent(isOutgoing: item.isOutgoing) }
        case .separator(let item):
            return AnyView(SelectTimelineStart(itemID: item.id, runtime: runtime) {
                SelectTimelineDateChip(text: item.timestamp.formattedDateSeparator())
            })
        case .readMarker:
            return AnyView(SelectTimelineReadMarker())
        case .state(let item):
            return AnyView(SelectTimelineEvents(item))
        case .group(let item):
            return AnyView(SelectTimelineEvents(item))
        case .encrypted(let item):
            return AnyView(SelectTimelineUndecryptableRow(item: item))
        case .callNotification(let item):
            return AnyView(SelectTimelineSystemRow(text: SelectSystemEvents.text(of: item)))
        case .callInvite:
            return AnyView(SelectTimelineSystemRow(text: SL10n.screenSelectTimelineUnsupported))
        case .timelineStart(let item):
            return AnyView(SelectTimelineStart(itemID: item.id, runtime: runtime) { original })
        case .paginationIndicator:
            return original
        }
    }
    
    @MainActor private func media(_ media: SelectMedia, of item: EventBasedTimelineItemProtocol, _ viewState: RoomTimelineItemViewState) -> AnyView {
        message(item, viewState, style: media.caption == nil ? .media : .captionedMedia) {
            SelectMediaContent(media: media, isOutgoing: item.isOutgoing)
        }
    }
    
    @MainActor private func galleryStyle(_ item: GalleryRoomTimelineItem) -> SelectTimelineMessageStyle {
        guard SelectGalleryLayout.isGrid(item.content.items) else { return .file }
        return SelectMessageText.caption(item.content.caption, formatted: item.content.formattedCaption) == nil ? .media : .captionedMedia
    }
    
    @MainActor private func message(_ item: EventBasedTimelineItemProtocol,
                                    _ viewState: RoomTimelineItemViewState,
                                    style: SelectTimelineMessageStyle = .bubble,
                                    @ViewBuilder content: () -> some View) -> AnyView {
        AnyView(SelectTimelineMessage(item: item, groupStyle: viewState.groupStyle, runtime: runtime, style: style, content: content))
    }
}
