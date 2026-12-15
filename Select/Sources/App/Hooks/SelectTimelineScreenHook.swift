//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// Keeps the members' power levels for the role badges, and takes deleting and pinning from direct chats:
/// every menu builder, media preview included, reads these flags (AC-C5). The server refuses redactions in DMs anyway.
struct SelectTimelineScreenHook: TimelineScreenHookProtocol {
    let runtime: SelectRuntime
    
    func update(_ viewState: TimelineViewState, roomInfo: RoomInfoProxyProtocol) -> TimelineViewState {
        let powerLevels = roomInfo.powerLevels?.userPowerLevels ?? [:]
        if runtime.roomPowerLevels[roomInfo.id] != powerLevels {
            runtime.roomPowerLevels[roomInfo.id] = powerLevels
        }
        guard viewState.isDM else { return viewState }
        var viewState = viewState
        viewState.canCurrentUserRedactSelf = false
        viewState.canCurrentUserRedactOthers = false
        viewState.canCurrentUserPin = false
        return viewState
    }
}
