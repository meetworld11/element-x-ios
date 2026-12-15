//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import Foundation
import Observation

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
    }
    
    struct Request: Identifiable {
        let proxy: KnockRequestProxyProtocol
        var id: String {
            proxy.userID
        }
    }
    
    static let moderatorLevel: Int64 = 50
    static let adminLevel: Int64 = 100
    
    private(set) var members: [Member] = []
    private(set) var requests: [Request] = []
    private(set) var isWorking = false
    private(set) var hasFailed = false
    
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
        update(roomProxy.membersPublisher.value)
        if case .loaded(let requests) = roomProxy.knockRequestsStatePublisher.value {
            self.requests = requests.map(Request.init)
        }
        
        roomProxy.membersPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] members in self?.update(members) }
            .store(in: &cancellables)
        roomProxy.knockRequestsStatePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in
                if case .loaded(let requests) = state {
                    self?.requests = requests.filter { !(self?.removedUserIDs.contains($0.userID) ?? false) }.map(Request.init)
                }
            }
            .store(in: &cancellables)
    }
    
    var moderators: [Member] {
        members.filter(\.isModerator)
    }
    
    /// Members who can become moderators.
    var candidates: [Member] {
        members.filter { $0.powerLevel < Self.moderatorLevel && $0.id != ownUserID }
    }
    
    func load() async {
        await roomProxy.updateMembers()
    }
    
    func accept(_ request: Request) async {
        await perform { await request.proxy.accept().isSuccess } then: { self.dropRequest(request) }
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
            if let coverData, let media = await groupRooms?.coverMedia(coverData) {
                isSuccess = await self.roomProxy.uploadAvatar(media: media).isSuccess && isSuccess
            }
            if let group, let cityID, cityID != group.cityID, let apiClient {
                isSuccess = await apiClient.updateGroup(id: group.groupID, cityID: cityID).isSuccess && isSuccess
            }
            return isSuccess
        } then: { }
    }
    
    private func setPowerLevel(_ powerLevel: Int64, of member: Member) async {
        await perform { await self.roomProxy.updatePowerLevelsForUsers([(userID: member.id, powerLevel: powerLevel)]).isSuccess } then: {
            self.powerLevelChanges[member.id] = powerLevel
            self.update(self.roomProxy.membersPublisher.value)
        }
    }
    
    private func dropRequest(_ request: Request) {
        removedUserIDs.insert(request.proxy.userID)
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
