//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Observation

/// A group before joining: its details and the user's status from the backend
/// (`GET /groups/{id}`). Joining and asking go through the upstream join screen's view model.
@Observable
final class SelectGroupPreviewModel {
    /// How long a join or request gets to change the screen before the backend is asked why not.
    static let actionTimeout: Duration = .seconds(3)
    /// How often a waiting request is asked about.
    static let answerInterval: Duration = .seconds(5)
    
    private(set) var group: SelectGroup?
    private(set) var summary: SelectGroupSummary
    /// The nick of the group's admin, loaded when they have no name.
    private(set) var adminNick: String?
    
    @ObservationIgnored private let apiClient: SelectAPIClientProtocol
    @ObservationIgnored private let userProfiles: SelectUserProfiles
    @ObservationIgnored private let now: () -> Date
    
    /// `group` is what shows before `load()`, for previews.
    init(summary: SelectGroupSummary,
         apiClient: SelectAPIClientProtocol,
         userProfiles: SelectUserProfiles = .init(),
         group: SelectGroup? = nil,
         now: @escaping () -> Date = { .now }) {
        self.summary = summary
        self.apiClient = apiClient
        self.userProfiles = userProfiles
        self.group = group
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
        group?.reason.map(SelectModerationReason.localized)
    }
    
    /// The admin's name, else «@nick»; `nil` until either loads.
    var adminName: String? {
        group?.adminUserID.flatMap(userProfiles.name(of:)) ?? adminNick.map { "@\($0)" }
    }
    
    var adminAvatarURL: URL? {
        group?.adminUserID.flatMap(userProfiles.avatarURL(of:))
    }
    
    /// Requests and joins wait for `rejoinAllowedAt` after a rejection or a removal (AC-C18).
    var isWaitingToRejoin: Bool {
        SelectGroupRejoin.isWaiting(until: group?.rejoinAllowedAt, now: now())
    }
    
    /// The admin's reason or «Запрос отклонён»; `nil` for someone removed without a reason.
    var refusalTitle: String? {
        reason ?? (myStatus == .rejected ? SL10n.screenSelectGroupRequestRejected : nil)
    }
    
    /// «Повторить можно после …» while blocked.
    var rejoinText: String? {
        guard isWaitingToRejoin, let rejoinAllowedAt = group?.rejoinAllowedAt else { return nil }
        return SelectGroupRejoin.retryText(after: rejoinAllowedAt)
    }
    
    func load() async {
        switch await apiClient.group(id: summary.groupID) {
        case .success(let group):
            // The same answer, e.g. to a waiting request, doesn't draw the screen again.
            if self.group != group {
                self.group = group
            }
            await loadAdmin(of: group)
        case .failure(let error):
            MXLog.error("Failed loading the group \(summary.groupID): \(error)")
        }
    }
    
    /// The group shows without its admin until this answers, and when it can't.
    private func loadAdmin(of group: SelectGroup) async {
        guard let adminUserID = group.adminUserID else { return }
        await userProfiles.load([adminUserID])
        guard userProfiles.name(of: adminUserID) == nil, adminNick == nil,
              case let .success(profile) = await apiClient.profile(userID: adminUserID) else { return }
        adminNick = profile.nick
    }
    
    /// Asks the backend again when the membership changes under the open screen, e.g. the admin declines the request.
    func membershipDidChange(to mode: JoinRoomScreenMode) async {
        await load()
        // The backend hears of the change from the homeserver, maybe a moment after the app.
        if myStatus == .knocked, mode != .knocked {
            try? await Task.sleep(for: Self.actionTimeout)
            guard !Task.isCancelled else { return }
            await load()
        }
    }
    
    /// Asks for the answer to a waiting request until it's refused or the task is cancelled: a refused room leaves the room list,
    /// so the upstream view model stays at `.knocked`. Back in the app the pause is over, and it asks at once.
    func waitForAnswer(interval: Duration = answerInterval) async {
        while !isWaitingToRejoin {
            try? await Task.sleep(for: interval)
            guard !Task.isCancelled else { return }
            await load()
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
