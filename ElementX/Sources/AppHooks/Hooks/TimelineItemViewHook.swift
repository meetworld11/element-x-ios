//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI
import Synchronization

/// Lets a downstream build draw timeline items itself, keeping the upstream timeline and its view model.
nonisolated protocol TimelineItemViewHookProtocol: Sendable {
    /// The view of an item: `original` to keep the upstream one.
    @MainActor func view(for viewState: RoomTimelineItemViewState, original: AnyView) -> AnyView
}

struct DefaultTimelineItemViewHook: TimelineItemViewHookProtocol {
    func view(for viewState: RoomTimelineItemViewState, original: AnyView) -> AnyView {
        original
    }
}

/// The process-wide timeline item view hook, read by `RoomTimelineItemView`.
///
/// Global like `ScreenViewHooks`: the timeline cells are built without access to `AppHooks`.
nonisolated enum TimelineItemViewHooks {
    private static let storage = Mutex<any TimelineItemViewHookProtocol>(DefaultTimelineItemViewHook())
    
    static var hook: any TimelineItemViewHookProtocol {
        storage.withLock { $0 }
    }
    
    static func register(_ hook: any TimelineItemViewHookProtocol) {
        storage.withLock { $0 = hook }
    }
    
    static func reset() {
        storage.withLock { $0 = DefaultTimelineItemViewHook() }
    }
}
