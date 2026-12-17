//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Draws the timeline in the Select style (Figma «Группа (чат)», «Личный чат», «Группа: системные строки»).
///
/// Text messages and albums get the Select bubble, state events and dates the system rows, undecryptable messages
/// their notice, and every type Select doesn't draw yet the fallback bubble. Single media, voice, calls and
/// grouped state events keep the upstream views, themed by `SelectTheme`.
struct SelectTimelineItemViewHook: TimelineItemViewHookProtocol {
    let runtime: SelectRuntime
    
    func view(for viewState: RoomTimelineItemViewState, original: AnyView) -> AnyView {
        switch viewState.type {
        case .text(let item):
            AnyView(SelectTimelineMessage(item: item, groupStyle: viewState.groupStyle, runtime: runtime) {
                Text(item.content.formattedBody ?? AttributedString(item.body))
            })
        case .notice(let item):
            AnyView(SelectTimelineMessage(item: item, groupStyle: viewState.groupStyle, runtime: runtime) {
                Text(item.content.formattedBody ?? AttributedString(item.body))
            })
        case .emote(let item):
            AnyView(SelectTimelineMessage(item: item, groupStyle: viewState.groupStyle, runtime: runtime) {
                Text(item.content.formattedBody ?? AttributedString(item.body)).italic()
            })
        case .state(let item):
            AnyView(SelectTimelineSystemRow(text: item.body))
        case .separator(let item):
            AnyView(SelectTimelineDateChip(text: item.timestamp.formattedDateSeparator()))
        case .encrypted:
            AnyView(SelectTimelineSystemRow(text: SL10n.screenSelectTimelineUndecryptable, icon: .warningCircle))
        case .redacted(let item):
            AnyView(SelectTimelineMessage(item: item, groupStyle: viewState.groupStyle, runtime: runtime) {
                Text(SL10n.screenSelectTimelineDeleted).italic().foregroundStyle(.select.textSecondary)
            })
        case .gallery(let item):
            AnyView(SelectTimelineMessage(item: item, groupStyle: viewState.groupStyle, runtime: runtime) {
                SelectGalleryContent(item: item)
            })
        case .unsupported(let item as EventBasedTimelineItemProtocol),
             .poll(let item as EventBasedTimelineItemProtocol),
             .location(let item as EventBasedTimelineItemProtocol),
             .liveLocation(let item as EventBasedTimelineItemProtocol),
             .sticker(let item as EventBasedTimelineItemProtocol):
            AnyView(SelectTimelineMessage(item: item, groupStyle: viewState.groupStyle, runtime: runtime) {
                SelectTimelineFallbackContent()
            })
        default:
            original
        }
    }
}
