//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Observation

/// The joining the Select join screen does by itself, on the upstream view model: when to join, and whether it worked.
@Observable
final class SelectJoinRoomModel {
    /// The Select group of the room, once it's found.
    var group: SelectGroupPreviewModel?
    /// The automatic join didn't work: the screen offers to try again.
    private(set) var hasFailed = false
    /// How many times the user tried again: each one waits anew.
    private(set) var retryCount = 0
    
    /// The automatic action goes out once per screen; the upstream view model ignores a second join anyway.
    @ObservationIgnored private var hasSentAction = false
    @ObservationIgnored private let context: JoinRoomScreenViewModel.Context
    @ObservationIgnored private let autoAction: SelectJoinRoomAutoAction
    @ObservationIgnored private let runtime: SelectRuntime
    @ObservationIgnored private let joinTimeout: Duration
    
    init(context: JoinRoomScreenViewModel.Context,
         autoAction: SelectJoinRoomAutoAction,
         runtime: SelectRuntime,
         group: SelectGroupPreviewModel? = nil,
         joinTimeout: Duration = .seconds(SelectJoinRoomAutoAction.groupGracePeriod)) {
        self.context = context
        self.autoAction = autoAction
        self.runtime = runtime
        self.group = group
        self.joinTimeout = joinTimeout
    }
    
    /// Whether the screen joins by itself, now or after the grace period.
    var isAutomatic: Bool {
        autoAction.isAutomatic(mode, roomCreator: roomCreator, inviter: inviterID, myStatus: group?.myStatus)
    }
    
    /// Joins when the screen should by itself, and waits for the result. Runs again each time the screen shows.
    func joinAutomatically() async {
        // «Вступить» on the catalogue card: join once the screen can.
        let roomID = context.viewState.roomID
        if mode == .joinable, runtime.pendingJoinRoomID == roomID, group?.isWaitingToRejoin != true {
            runtime.pendingJoinRoomID = nil
            context.send(viewAction: .join)
            return
        }
        guard isAutomatic else { return }
        let start = Date.now
        while !hasSentAction {
            guard !Task.isCancelled else { return }
            if let action = autoAction.action(for: mode, roomCreator: roomCreator, inviter: inviterID, myStatus: group?.myStatus,
                                              elapsed: Date.now.timeIntervalSince(start)) {
                hasSentAction = true
                context.send(viewAction: action)
            } else {
                try? await Task.sleep(for: .seconds(1))
            }
        }
        await waitForJoin()
    }
    
    /// Joins again after a failure; the screen then runs `joinAutomatically()` for the new `retryCount`.
    func retry() {
        hasFailed = false
        retryCount += 1
        context.send(viewAction: .acceptInvite)
    }
    
    /// A join that hasn't left the screen after the timeout failed: the upstream toast is gone by then.
    private func waitForJoin() async {
        try? await Task.sleep(for: joinTimeout)
        if !Task.isCancelled, mode.isInvite {
            hasFailed = true
        }
    }
    
    private var mode: JoinRoomScreenMode {
        context.viewState.mode
    }
    
    private var inviterID: String? {
        context.viewState.roomDetails?.inviter?.id
    }
    
    /// Every Select group is created by the bot.
    private var roomCreator: String? {
        group == nil ? nil : autoAction.botUserID
    }
}
