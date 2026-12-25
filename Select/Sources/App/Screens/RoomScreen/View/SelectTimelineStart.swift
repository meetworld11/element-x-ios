//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The start of a chat: over its first item a direct chat says that it's encrypted, an open group what new members see.
///
/// Upstream has no start item in direct chats, so the timeline hook wraps the dates in it too: a timeline loaded to its start
/// begins with one.
struct SelectTimelineStart<Content: View>: View {
    @Environment(\.timelineContext) private var context
    let itemID: TimelineItemIdentifier
    let runtime: SelectRuntime
    @ViewBuilder let content: Content
    
    var body: some View {
        VStack(spacing: 0) {
            if let context {
                SelectTimelineStartNotice(context: context, itemID: itemID, runtime: runtime)
            }
            content
        }
    }
}

/// Observes the timeline, as a cell isn't built again when the chat turns out to be loaded to its start.
private struct SelectTimelineStartNotice: View {
    @ObservedObject var context: TimelineViewModelType.Context
    let itemID: TimelineItemIdentifier
    let runtime: SelectRuntime
    
    var body: some View {
        if context.viewState.isSelectChatStart(itemID) {
            Group {
                if context.viewState.isDM {
                    // An empty chat says it in the middle of the screen.
                    if !context.viewState.isSelectChatEmpty {
                        SelectEncryptionNotice(text: SL10n.screenSelectTimelineEncryptionNotice)
                    }
                } else if runtime.knownGroups[context.viewState.roomID]?.kind == .open {
                    SelectEncryptionNotice(icon: .globe, text: SL10n.screenSelectRoomOpenGroupNotice)
                }
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.top, Spacing.s16)
        }
    }
}

// MARK: - Previews

struct SelectTimelineStart_Previews: PreviewProvider, TestablePreview {
    static let chat = SelectRoomScreen_Previews.direct(SelectRoomScreen_Previews.directItems)
    
    static let openGroup = SelectRoomScreen_Previews.group(SelectRoomScreen_Previews.groupItems, kind: .open)
    
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            ForEach([chat, openGroup], id: \.timeline.context.viewState.roomID) { chat in
                SelectTimelineStart(itemID: SelectRoomScreen_Previews.today.id, runtime: SelectRoomScreen_Previews.runtime) {
                    SelectTimelineDateChip(text: "Сегодня")
                }
                .environment(\.timelineContext, chat.timeline.context)
            }
        }
        .padding(.bottom, Spacing.s16)
        .background(Color.select.bgTimeline)
        .previewLayout(.sizeThatFits)
    }
}
