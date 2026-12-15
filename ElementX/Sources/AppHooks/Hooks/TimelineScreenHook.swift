//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// Lets a downstream build adjust what the timeline allows, e.g. no deleting in direct chats.
nonisolated protocol TimelineScreenHookProtocol: Sendable {
    /// The view state after each update from `roomInfo`, as the timeline should use it.
    @MainActor func update(_ viewState: TimelineViewState, roomInfo: RoomInfoProxyProtocol) -> TimelineViewState
}

struct DefaultTimelineScreenHook: TimelineScreenHookProtocol {
    func update(_ viewState: TimelineViewState, roomInfo: RoomInfoProxyProtocol) -> TimelineViewState {
        viewState
    }
}
