//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
@testable import ElementX
import Foundation
import Testing

struct SelectGroupManagementTests {
    static let ownUserID = "@alice:select.test"
    
    @Test("The admin's lists leave out the bot and anyone not in the group")
    func members() {
        let model = makeModel()
        
        #expect(Set(model.members.map(\.id)) == [Self.ownUserID, "@olga:select.test", "@maria:select.test"])
        #expect(model.moderators.isEmpty)
        #expect(model.candidates.map(\.id) == ["@maria:select.test"])
    }
    
    @Test("A moderator gets power level 50 and moves to the moderators; revoking moves them back")
    func moderators() async throws {
        let room = makeRoom()
        let model = makeModel(room: room)
        let maria = try #require(model.candidates.first)
        
        await model.assignModerator(maria)
        
        #expect(room.updatePowerLevelsForUsersReceivedUpdates?.first?.userID == "@maria:select.test")
        #expect(room.updatePowerLevelsForUsersReceivedUpdates?.first?.powerLevel == 50)
        #expect(model.moderators.map(\.id) == ["@maria:select.test"])
        
        try await model.revokeModerator(#require(model.moderators.first))
        #expect(model.moderators.isEmpty)
    }
    
    @Test("Removing a member kicks them from the room and the list")
    func remove() async throws {
        let room = makeRoom()
        let model = makeModel(room: room)
        let maria = try #require(model.members.first { $0.id == "@maria:select.test" })
        
        await model.remove(maria, reason: nil)
        
        #expect(room.kickUserReasonReceivedArguments?.userID == "@maria:select.test")
        #expect(!model.members.contains { $0.id == "@maria:select.test" })
    }
    
    @Test("Saving sends the changed name and description only")
    func saveSettings() async {
        let room = makeRoom()
        room.setNameReturnValue = .success(())
        room.setTopicReturnValue = .success(())
        let model = makeModel(room: room)
        model.name = "Ужины на Тверской"
        
        await model.saveSettings()
        
        #expect(room.setNameReceivedName == "Ужины на Тверской")
        #expect(room.setTopicCallsCount == 0)
        #expect(!model.hasFailed)
    }
    
    @Test("A join request is accepted, or declined with a reason as a kick that carries it")
    func requests() async throws {
        let anna = KnockRequestProxyMock(.init(eventID: "$knock1", userID: "@anna:select.test", displayName: "Анна", reason: "Живу в центре"))
        let igor = KnockRequestProxyMock(.init(eventID: "$knock2", userID: "@igor:select.test", displayName: "Игорь"))
        let room = SelectTimelineFixtures.group(id: "!group:select.test", ownUserID: Self.ownUserID, ownPowerLevel: 100)
        room.knockRequestsStatePublisher = CurrentValueSubject(.loaded([anna, igor])).asCurrentValuePublisher()
        let model = makeModel(room: room)
        #expect(model.requests.map(\.id) == ["@anna:select.test", "@igor:select.test"])
        
        try await model.accept(#require(model.requests.first))
        #expect(anna.acceptCallsCount == 1)
        
        try await model.decline(#require(model.requests.first), reason: " Заполните профиль ")
        #expect(room.kickUserReasonReceivedArguments?.userID == "@igor:select.test")
        #expect(room.kickUserReasonReceivedArguments?.reason == "Заполните профиль")
        #expect(model.requests.isEmpty)
    }
    
    @Test("A refusal without a reason is a plain decline; a failed action says so")
    func declineWithoutReason() async throws {
        let request = KnockRequestProxyMock(.init(eventID: "$knock", userID: "@anna:select.test"))
        let room = SelectTimelineFixtures.group(id: "!group:select.test", ownUserID: Self.ownUserID, ownPowerLevel: 100)
        room.knockRequestsStatePublisher = CurrentValueSubject(.loaded([request])).asCurrentValuePublisher()
        let model = makeModel(room: room)
        
        try await model.decline(#require(model.requests.first), reason: "  ")
        #expect(request.declineCallsCount == 1)
        
        room.kickUserReasonReturnValue = .failure(.sdkError(ClientProxyMockError.generic))
        try await model.remove(#require(model.members.first { $0.id == "@maria:select.test" }), reason: nil)
        #expect(model.hasFailed)
        #expect(model.members.contains { $0.id == "@maria:select.test" })
    }
    
    @Test("Saving a new city goes to the backend for a group it knows")
    func saveCity() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        let group = SelectGroupSummary(groupID: "g", roomID: "!group:select.test", kind: .open, name: "Ужин в центре", cityID: "moscow", memberCount: 3, myStatus: .joined)
        let model = SelectGroupManagementModel(roomProxy: makeRoom(), ownUserID: Self.ownUserID, apiClient: apiClient, group: group, groupRooms: nil)
        #expect(model.cityID == "moscow")
        model.cityID = "dubai"
        
        await model.saveSettings()
        
        #expect(apiClient.updateGroupIdCityIDReceivedArguments?.cityID == "dubai")
        #expect(!model.hasFailed)
    }
    
    @Test("Saving the upstream privacy screen can't change the history visibility (AC-C17)")
    func securityAndPrivacyHook() {
        let permissions = SecurityAndPrivacyScreenPermissions(canEditAddress: true, canEditJoinRule: true, canEnableEncryption: true, canEditHistoryVisibility: true)
        
        let updated = SelectSecurityAndPrivacyScreenHook().update(permissions)
        
        #expect(!updated.canEditHistoryVisibility)
        #expect(updated.canEditJoinRule)
    }
    
    @Test("The bot isn't offered as a mention")
    func mentions() {
        let bot = SuggestionItem(suggestionType: .user(.init(id: "@select:select.test", displayName: "Модерация Select", avatarURL: nil)),
                                 range: .init(), rawSuggestionText: "")
        let maria = SuggestionItem(suggestionType: .user(.init(id: "@maria:select.test", displayName: "Мария", avatarURL: nil)),
                                   range: .init(), rawSuggestionText: "")
        
        #expect(SelectBot.filter([bot, maria], ownUserID: Self.ownUserID) == [maria])
    }
    
    // MARK: - Helpers
    
    private func makeRoom() -> JoinedRoomProxyMock {
        SelectTimelineFixtures.group(id: "!group:select.test", ownUserID: Self.ownUserID, ownPowerLevel: 100)
    }
    
    private func makeModel(room: JoinedRoomProxyMock? = nil) -> SelectGroupManagementModel {
        SelectGroupManagementModel(roomProxy: room ?? makeRoom(), ownUserID: Self.ownUserID, apiClient: nil, group: nil, groupRooms: nil)
    }
}
