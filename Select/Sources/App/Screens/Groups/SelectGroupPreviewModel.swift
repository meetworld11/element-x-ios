//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Observation

/// A group before joining (Figma «Группа до вступления»): its details and the user's status from the backend
/// (`GET /groups/{id}`). Joining and asking go through the upstream join screen's view model.
@MainActor @Observable
final class SelectGroupPreviewModel {
    /// How long a join or request gets to change the screen before the backend is asked why not.
    static let actionTimeout: Duration = .seconds(3)
    
    private(set) var group: SelectGroup?
    private(set) var summary: SelectGroupSummary
    
    @ObservationIgnored private let apiClient: SelectAPIClientProtocol
    @ObservationIgnored private let now: () -> Date
    
    init(summary: SelectGroupSummary, apiClient: SelectAPIClientProtocol, now: @escaping () -> Date = { .now }) {
        self.summary = summary
        self.apiClient = apiClient
        self.now = now
    }
    
    var name: String {
        group?.name ?? summary.name
    }
    
    var description: String? {
        group?.description ?? summary.description
    }
    
    var kind: SelectGroupKind {
        group?.kind ?? summary.kind
    }
    
    var memberCount: Int {
        group?.memberCount ?? summary.memberCount
    }
    
    var myStatus: SelectMyGroupStatus {
        group?.myStatus ?? summary.myStatus
    }
    
    var reason: String? {
        group?.reason
    }
    
    /// Requests and joins wait for `rejoinAllowedAt` after a rejection or a removal (AC-C18).
    var isBlocked: Bool {
        SelectGroupRejoin.isBlocked(until: group?.rejoinAllowedAt, now: now())
    }
    
    /// «Снова можно после …» while blocked.
    var rejoinText: String? {
        guard isBlocked, let rejoinAllowedAt = group?.rejoinAllowedAt else { return nil }
        return SelectGroupRejoin.againText(rejoinAllowedAt)
    }
    
    func load() async {
        switch await apiClient.group(id: summary.groupID) {
        case .success(let group):
            self.group = group
        case .failure(let error):
            MXLog.error("Failed loading the group \(summary.groupID): \(error)")
        }
    }
    
    /// Asks the backend again when a join or request didn't get anywhere: the upstream view model drops the
    /// server's reason (only `.forbidden` or a toast).
    func didSendJoinAction(modeBefore: JoinRoomScreenMode, modeAfter: () -> JoinRoomScreenMode) async {
        try? await Task.sleep(for: Self.actionTimeout)
        let mode = modeAfter()
        if mode == modeBefore || mode == .forbidden {
            await load()
        }
    }
}
