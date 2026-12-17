//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The start of a direct chat: the encryption notice over its first item (Figma 1:689).
///
/// Upstream has no start item in direct chats, so the timeline hook wraps the dates in it: a timeline loaded to its start
/// begins with one.
struct SelectTimelineStart<Content: View>: View {
    @Environment(\.timelineContext) private var context
    let itemID: TimelineItemIdentifier
    @ViewBuilder let content: Content
    
    var body: some View {
        VStack(spacing: 0) {
            if let context {
                SelectTimelineStartNotice(context: context, itemID: itemID)
            }
            content
        }
    }
}

/// Observes the timeline, as a cell isn't built again when the chat turns out to be loaded to its start.
private struct SelectTimelineStartNotice: View {
    @ObservedObject var context: TimelineViewModelType.Context
    let itemID: TimelineItemIdentifier
    
    var body: some View {
        if context.viewState.isSelectChatStart(itemID) {
            SelectEncryptionNotice(text: SL10n.screenSelectTimelineEncryptionNotice)
                .padding(.horizontal, Spacing.s16)
                .padding(.top, Spacing.s16)
        }
    }
}

// MARK: - Previews

struct SelectTimelineStart_Previews: PreviewProvider, TestablePreview {
    static let chat = SelectRoomScreen_Previews.direct(SelectRoomScreen_Previews.directItems)
    
    static var previews: some View {
        SelectTimelineStart(itemID: SelectRoomScreen_Previews.today.id) {
            SelectTimelineDateChip(text: "Сегодня")
        }
        .environment(\.timelineContext, chat.timeline.context)
        .padding(.bottom, Spacing.s16)
        .background(Color.select.bgTimeline)
        .previewLayout(.sizeThatFits)
    }
}
