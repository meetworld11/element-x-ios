//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// Direct chats can't be deleted from or pinned: every menu builder, media preview included, reads these flags
/// (AC-C5). The server refuses redactions in DMs anyway.
struct SelectTimelineScreenHook: TimelineScreenHookProtocol {
    func update(_ viewState: TimelineViewState) -> TimelineViewState {
        guard viewState.isDM else { return viewState }
        var viewState = viewState
        viewState.canCurrentUserRedactSelf = false
        viewState.canCurrentUserRedactOthers = false
        viewState.canCurrentUserPin = false
        return viewState
    }
}
