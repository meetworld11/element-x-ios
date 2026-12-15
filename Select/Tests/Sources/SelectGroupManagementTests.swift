//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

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
