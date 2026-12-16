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
    /// The nick of the group's admin, once their profile loads.
    private(set) var adminNick: String?
    
    @ObservationIgnored private let apiClient: SelectAPIClientProtocol
    @ObservationIgnored private let now: () -> Date
    
    /// `group` and `adminNick` are what shows before `load()`, for previews.
    init(summary: SelectGroupSummary,
         apiClient: SelectAPIClientProtocol,
         group: SelectGroup? = nil,
         adminNick: String? = nil,
         now: @escaping () -> Date = { .now }) {
        self.summary = summary
        self.apiClient = apiClient
        self.group = group
        self.adminNick = adminNick
        self.now = now
    }
    
    var name: String {
        group?.name ?? summary.name
    }
    
    var description: String? {
        group?.description ?? summary.description
    }
    
    var cover: URL? {
        group?.cover ?? summary.cover
    }
    
    var cityID: String {
        group?.cityID ?? summary.cityID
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
            await loadAdmin(of: group)
        case .failure(let error):
            MXLog.error("Failed loading the group \(summary.groupID): \(error)")
        }
    }
    
    /// The group shows without its admin's nick until this answers, and when it can't.
    private func loadAdmin(of group: SelectGroup) async {
        guard adminNick == nil, let adminUserID = group.adminUserID,
              case let .success(profile) = await apiClient.profile(userID: adminUserID) else { return }
        adminNick = profile.nick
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
