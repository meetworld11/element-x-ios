//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import Foundation
import Observation

/// Why an admin declines a join request (Figma «Управление группой: отклонить с причиной» 1:4220).
enum SelectDeclineReason: CaseIterable {
    case city
    case profile
    case other
    
    var title: String {
        switch self {
        case .city: SL10n.screenSelectGroupManagementDeclineReasonCity
        case .profile: SL10n.screenSelectGroupManagementDeclineReasonProfile
        case .other: SL10n.screenSelectGroupManagementDeclineReasonOther
        }
    }
    
    /// What the user reads: the picked reason and the comment; «Другая причина» says nothing by itself.
    static func text(_ reason: SelectDeclineReason?, comment: String) -> String {
        let comment = comment.trimmingCharacters(in: .whitespacesAndNewlines)
        return [reason == .other ? nil : reason?.title, comment.isEmpty ? nil : comment].compactMap(\.self).joined(separator: ". ")
    }
}

/// Running a group as its admin (Figma «Управление группой», «Модераторы группы», «Настройки группы»): join
/// requests, members, moderators and the group's details. Matrix does the work: knocks, kicks, power levels.
@MainActor @Observable
final class SelectGroupManagementModel {
    /// A member as the admin's lists show them; the bot is never one (AC-C18).
    struct Member: Identifiable, Equatable {
        let id: String
        let name: String
        let avatarURL: URL?
        let powerLevel: Int64
        
        var isModerator: Bool {
            powerLevel >= SelectGroupManagementModel.moderatorLevel && powerLevel < SelectGroupManagementModel.adminLevel
        }
        
        var isAdmin: Bool {
            powerLevel >= SelectGroupManagementModel.adminLevel
        }
        
        var roleTitle: String {
            if isAdmin {
                SL10n.commonRoleAdmin
            } else if isModerator {
                SL10n.commonRoleModerator
            } else {
                SL10n.commonRoleMember
            }
        }
    }
    
    struct Request: Identifiable {
        let proxy: KnockRequestProxyProtocol
        
        var id: String {
            proxy.userID
        }
        
        var name: String {
            proxy.displayName ?? proxy.userID
        }
        
        /// «…». around what the person wrote, `nil` without a message.
        var quotedReason: String? {
            let reason = (proxy.reason ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !reason.isEmpty else { return nil }
            return "«\(reason.hasSuffix(".") ? String(reason.dropLast()) : reason)»."
        }
    }
    
    static let moderatorLevel: Int64 = 50
    static let adminLevel: Int64 = 100
    /// An accepted person joins a moment later, by the server or their own app.
    static let joinCheckInterval: Duration = .seconds(2)
    static let joinCheckCount = 5
    
    private(set) var members: [Member] = []
    private(set) var requests: [Request] = []
    private(set) var isWorking = false
    private(set) var hasFailed = false
    private var roomCoverURL: URL?
    
    var name = ""
    var topic = ""
    var coverData: Data?
    var cityID: String?
    
    @ObservationIgnored let roomProxy: JoinedRoomProxyProtocol
    @ObservationIgnored private let ownUserID: String
    @ObservationIgnored private let apiClient: SelectAPIClientProtocol?
    @ObservationIgnored private let group: SelectGroupSummary?
    @ObservationIgnored private let groupRooms: SelectGroupRoomsProtocol?
    /// Power levels this screen changed: the room's members update later.
    @ObservationIgnored private var powerLevelChanges: [String: Int64] = [:]
    @ObservationIgnored private var removedUserIDs: Set<String> = []
    /// The requests answered here, by event: the room drops them later, and the person may ask again.
    @ObservationIgnored private var answeredRequestIDs: Set<String> = []
    @ObservationIgnored private var joinRequestsObservation: AnyCancellable?
    @ObservationIgnored private var hasFollowedRequests = false
    @ObservationIgnored private var cancellables = Set<AnyCancellable>()
    
    init(roomProxy: JoinedRoomProxyProtocol,
         ownUserID: String,
         apiClient: SelectAPIClientProtocol?,
         group: SelectGroupSummary?,
         groupRooms: SelectGroupRoomsProtocol?) {
        self.roomProxy = roomProxy
        self.ownUserID = ownUserID
        self.apiClient = apiClient
        self.group = group
        self.groupRooms = groupRooms
        
        let info = roomProxy.infoPublisher.value
        name = info.displayName ?? group?.name ?? ""
        topic = info.topic ?? group?.description ?? ""
        cityID = group?.cityID
        roomCoverURL = info.avatarURL
        update(roomProxy.membersPublisher.value)
        if case .loaded(let requests) = roomProxy.knockRequestsStatePublisher.value {
            self.requests = requests.map(Request.init)
        }
        
        roomProxy.infoPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] info in self?.roomCoverURL = info.avatarURL }
            .store(in: &cancellables)
        // Someone joined or left.
        roomProxy.infoPublisher
            .map(\.joinedMembersCount)
            .removeDuplicates()
            .dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                Task { await self?.loadMembers() }
            }
            .store(in: &cancellables)
        roomProxy.membersPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] members in self?.update(members) }
            .store(in: &cancellables)
        roomProxy.knockRequestsStatePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in
                // The room's own list loads only with its sliding sync subscription; once the requests are followed, it's out of date.
                if let self, !hasFollowedRequests, case .loaded(let requests) = state {
                    update(requests)
                }
            }
            .store(in: &cancellables)
    }
    
    /// The cover now in the room, until a new one is saved.
    var coverURL: URL? {
        roomCoverURL ?? group?.cover
    }
    
    var memberCount: Int {
        members.count
    }
    
    var moderators: [Member] {
        members.filter(\.isModerator)
    }
    
    /// Members who can become moderators.
    var candidates: [Member] {
        members.filter { $0.powerLevel < Self.moderatorLevel && $0.id != ownUserID }
    }
    
    func load() async {
        // Leaves the sliding sync subscriptions alone, unlike `subscribeForUpdates()`.
        roomProxy.subscribeToRoomInfoUpdates()
        followRequests()
        await loadMembers()
    }
    
    func loadMembers() async {
        await roomProxy.updateMembers()
    }
    
    /// Follows the join requests: `roomProxy` sends them only once it's subscribed for updates.
    func followRequests() {
        guard joinRequestsObservation == nil else { return }
        joinRequestsObservation = groupRooms?.observeJoinRequests(roomProxy.id) { [weak self] requests in
            self?.hasFollowedRequests = true
            self?.update(requests)
        }
    }
    
    func accept(_ request: Request) async {
        await perform { await request.proxy.accept().isSuccess } then: {
            self.dropRequest(request)
            Task { [weak self] in await self?.waitForMember(request.proxy.userID) }
        }
    }
    
    /// A refusal with its reason: rejecting a knock is a kick with a reason in Matrix.
    func decline(_ request: Request, reason: String) async {
        let reason = reason.trimmingCharacters(in: .whitespacesAndNewlines)
        await perform {
            reason.isEmpty ? await request.proxy.decline().isSuccess : await self.roomProxy.kickUser(request.proxy.userID, reason: reason).isSuccess
        } then: {
            self.dropRequest(request)
        }
    }
    
    func remove(_ member: Member, reason: String?) async {
        await perform { await self.roomProxy.kickUser(member.id, reason: reason).isSuccess } then: {
            self.removedUserIDs.insert(member.id)
            self.members.removeAll { $0.id == member.id }
        }
    }
    
    func assignModerator(_ member: Member) async {
        await setPowerLevel(Self.moderatorLevel, of: member)
    }
    
    func revokeModerator(_ member: Member) async {
        await setPowerLevel(0, of: member)
    }
    
    /// Saves what changed: name and description in the room, the cover as its avatar, the city on the backend.
    func saveSettings() async {
        let info = roomProxy.infoPublisher.value
        await perform {
            var isSuccess = true
            if name != (info.displayName ?? "") {
                isSuccess = await self.roomProxy.setName(self.name).isSuccess && isSuccess
            }
            if topic != (info.topic ?? "") {
                isSuccess = await self.roomProxy.setTopic(self.topic).isSuccess && isSuccess
            }
            if let coverData {
                if let media = await groupRooms?.coverMedia(coverData) {
                    isSuccess = await self.roomProxy.uploadAvatar(media: media).isSuccess && isSuccess
                } else {
                    isSuccess = false
                }
            }
            if let group, let cityID, cityID != group.cityID, let apiClient {
                isSuccess = await apiClient.updateGroup(id: group.groupID, cityID: cityID).isSuccess && isSuccess
            }
            return isSuccess
        } then: {
            // The next save doesn't upload it again.
            self.coverData = nil
        }
    }
    
    /// After the alert.
    func dismissFailure() {
        hasFailed = false
    }
    
    private func setPowerLevel(_ powerLevel: Int64, of member: Member) async {
        await perform { await self.roomProxy.updatePowerLevelsForUsers([(userID: member.id, powerLevel: powerLevel)]).isSuccess } then: {
            self.powerLevelChanges[member.id] = powerLevel
            self.update(self.roomProxy.membersPublisher.value)
        }
    }
    
    /// Loads the members again until `userID` is one of them.
    private func waitForMember(_ userID: String) async {
        for _ in 0..<Self.joinCheckCount where !roomProxy.membersPublisher.value.contains(where: { $0.userID == userID && $0.membership == .join }) {
            try? await Task.sleep(for: Self.joinCheckInterval)
            await loadMembers()
        }
    }
    
    private func dropRequest(_ request: Request) {
        answeredRequestIDs.insert(request.proxy.eventID)
        requests.removeAll { $0.id == request.id }
    }
    
    private func perform(_ work: () async -> Bool, then onSuccess: () -> Void) async {
        isWorking = true
        defer { isWorking = false }
        if await work() {
            hasFailed = false
            onSuccess()
        } else {
            hasFailed = true
        }
    }
    
    private func update(_ requests: [KnockRequestProxyProtocol]) {
        self.requests = requests.filter { !answeredRequestIDs.contains($0.eventID) }.map(Request.init)
    }
    
    private func update(_ roomMembers: [RoomMemberProxyProtocol]) {
        members = roomMembers
            .filter { $0.membership == .join && !SelectBot.isBot($0.userID, ownUserID: ownUserID) && !removedUserIDs.contains($0.userID) }
            .map { member in
                Member(id: member.userID,
                       name: member.displayName ?? member.userID,
                       avatarURL: member.avatarURL,
                       powerLevel: powerLevelChanges[member.userID] ?? Self.value(of: member.powerLevel))
            }
            .sorted { ($0.powerLevel, $1.name) > ($1.powerLevel, $0.name) }
    }
}

private extension SelectGroupManagementModel {
    /// Creators have an infinite level: above an admin.
    static func value(of powerLevel: RoomPowerLevel) -> Int64 {
        switch powerLevel {
        case .value(let value): Int64(value)
        case .infinite: .max
        }
    }
}

private extension Result {
    var isSuccess: Bool {
        if case .success = self {
            true
        } else {
            false
        }
    }
}
