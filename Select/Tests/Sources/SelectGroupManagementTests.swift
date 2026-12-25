//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
@testable import ElementX
import Foundation
import MatrixRustSDK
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
        #expect(model.requests.map(\.name) == ["Анна", "Игорь"])
        
        try await model.accept(#require(model.requests.first))
        #expect(anna.acceptCallsCount == 1)
        
        try await model.decline(#require(model.requests.first), reason: " Заполните профиль ")
        #expect(room.kickUserReasonReceivedArguments?.userID == "@igor:select.test")
        #expect(room.kickUserReasonReceivedArguments?.reason == "Заполните профиль")
        #expect(model.requests.isEmpty)
    }
    
    @Test("The join requests are followed once, without the room's sliding sync subscription, which the open chat would lose")
    func followRequests() async {
        let room = makeRoom()
        let rooms = GroupRoomsMock(joinedRoomIDs: [])
        let anna = KnockRequestProxyMock(.init(eventID: "$1", userID: "@anna:select.test", displayName: "Анна"))
        let igor = KnockRequestProxyMock(.init(eventID: "$2", userID: "@igor:select.test", displayName: "Игорь"))
        let requests = CurrentValueSubject<[KnockRequestProxyProtocol], Never>([anna])
        rooms.joinRequests[room.id] = requests
        let model = SelectGroupManagementModel(roomProxy: room, ownUserID: Self.ownUserID, apiClient: nil, group: nil, groupRooms: rooms)
        
        await model.load()
        await model.load()
        #expect(model.requests.map(\.name) == ["Анна"])
        requests.send([anna, igor])
        #expect(model.requests.map(\.name) == ["Анна", "Игорь"])
        
        #expect(rooms.followedRoomIDs == [room.id])
        #expect(room.subscribeForUpdatesCallsCount == 0)
        #expect(room.updateMembersCallsCount == 2)
        #expect(room.subscribeToRoomInfoUpdatesCalled)
    }
    
    @Test("An accepted person, who joins a moment later, shows without opening the screen again")
    func acceptedMember() async throws {
        let room = makeRoom()
        let members = CurrentValueSubject<[RoomMemberProxyProtocol], Never>(room.membersPublisher.value)
        room.membersPublisher = members.asCurrentValuePublisher()
        let anna = KnockRequestProxyMock(.init(eventID: "$knock", userID: "@anna:select.test", displayName: "Анна"))
        room.knockRequestsStatePublisher = CurrentValueSubject(.loaded([anna])).asCurrentValuePublisher()
        room.updateMembersClosure = { @MainActor in
            members.send(members.value + [RoomMemberProxyMock(with: .init(userID: "@anna:select.test", displayName: "Анна", membership: .join))])
        }
        let model = makeModel(room: room)
        
        try await model.accept(#require(model.requests.first))
        #expect(!model.isWorking)
        #expect(!model.members.contains { $0.id == "@anna:select.test" })
        #expect(model.memberCount == 3)
        
        try await deferFulfillment(model.observe(\.memberCount)) { $0 == 4 }.fulfill()
        #expect(model.members.contains { $0.id == "@anna:select.test" })
        #expect(room.updateMembersCallsCount == 1)
    }
    
    @Test("The room's changes reach the screen: the new cover, and the members once their number changes")
    func roomUpdates() async throws {
        let room = makeRoom()
        let info = CurrentValueSubject<RoomInfoProxyProtocol, Never>(room.infoPublisher.value)
        room.infoPublisher = info.asCurrentValuePublisher()
        let model = makeModel(room: room)
        #expect(model.coverURL == nil)
        
        let updated = try #require(JoinedRoomProxyMock(.init(id: room.id, avatarURL: .mockMXCAvatar)).infoPublisher.value as? RoomInfoProxyMock)
        updated.joinedMembersCount = info.value.joinedMembersCount + 1
        
        await waitForConfirmation("The members are loaded again", timeout: .seconds(10)) { confirmation in
            room.updateMembersClosure = { confirmation() }
            info.send(updated)
        }
        #expect(model.coverURL == .mockMXCAvatar)
    }
    
    @Test("Everyone in the list has their role")
    func roleTitles() {
        func title(_ powerLevel: Int64) -> String {
            SelectGroupManagementModel.Member(id: "@maria:select.test", name: "Мария", avatarURL: nil, powerLevel: powerLevel).roleTitle
        }
        
        #expect(title(0) == "Участник")
        #expect(title(50) == "Модератор")
        #expect(title(100) == "Админ")
        #expect(title(.max) == "Админ")
    }
    
    @Test("The message of a request shows in quotes with one full stop, an empty one doesn't",
          arguments: [("Живу в центре", "«Живу в центре»."), (" Живу в центре.\n", "«Живу в центре»."), ("Можно к вам?", "«Можно к вам?»."), (" ", nil), (nil, nil)] as [(String?, String?)])
    func quotedReason(reason: String?, text: String?) {
        let request = SelectGroupManagementModel.Request(proxy: KnockRequestProxyMock(.init(eventID: "$knock", userID: "@anna:select.test", reason: reason)))
        #expect(request.quotedReason == text)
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
    
    @Test("An accepted person joins the members; a new request after a refusal shows again")
    func answeredRequests() async throws {
        let room = makeRoom()
        let members = CurrentValueSubject<[RoomMemberProxyProtocol], Never>(room.membersPublisher.value)
        room.membersPublisher = members.asCurrentValuePublisher()
        let anna = KnockRequestProxyMock(.init(eventID: "$knock1", userID: "@anna:select.test", displayName: "Анна"))
        let igor = KnockRequestProxyMock(.init(eventID: "$knock2", userID: "@igor:select.test", displayName: "Игорь"))
        let requests = CurrentValueSubject<KnockRequestsState, Never>(.loaded([anna, igor]))
        room.knockRequestsStatePublisher = requests.asCurrentValuePublisher()
        let model = makeModel(room: room)
        
        try await model.accept(#require(model.requests.first))
        try await model.decline(#require(model.requests.first), reason: "")
        #expect(model.requests.isEmpty)
        
        members.send(members.value + [RoomMemberProxyMock(with: .init(userID: "@anna:select.test", displayName: "Анна", membership: .join))])
        requests.send(.loaded([igor, KnockRequestProxyMock(.init(eventID: "$knock3", userID: "@igor:select.test", displayName: "Игорь"))]))
        
        try await deferFulfillment(model.observe(\.memberCount)) { $0 == 4 }.fulfill()
        try await deferFulfillment(model.observe(\.requests.count)) { $0 == 1 }.fulfill()
        #expect(model.members.contains { $0.id == "@anna:select.test" })
        #expect(model.requests.map(\.proxy.eventID) == ["$knock3"])
    }
    
    @Test("A saved cover isn't uploaded again; one that can't be read stays, and the alert dismisses the failure")
    func savedCover() async {
        let room = makeRoom()
        room.uploadAvatarMediaReturnValue = .success(())
        let rooms = GroupRoomsMock(joinedRoomIDs: [])
        let model = SelectGroupManagementModel(roomProxy: room, ownUserID: Self.ownUserID, apiClient: nil, group: nil, groupRooms: rooms)
        model.coverData = Data([1])
        
        await model.saveSettings()
        #expect(model.hasFailed)
        #expect(model.coverData == Data([1]))
        model.dismissFailure()
        #expect(!model.hasFailed)
        
        rooms.media = .file(fileURL: .temporaryDirectory, fileInfo: .init(mimetype: nil, size: nil, thumbnailInfo: nil, thumbnailSource: nil))
        await model.saveSettings()
        await model.saveSettings()
        #expect(room.uploadAvatarMediaCallsCount == 1)
        #expect(model.coverData == nil)
        #expect(!model.hasFailed)
    }
    
    @Test("A reason goes out as a code with the comment, and is read in the reader's language",
          arguments: [ReasonCase(code: .city, encoded: "[city]", text: "Не подходит город"),
                      ReasonCase(code: .profile, comment: " Добавьте фото\nи город ", encoded: "[profile] Добавьте фото\nи город", text: "Нет заполненного профиля. Добавьте фото\nи город"),
                      ReasonCase(code: .rules, encoded: "[rules]", text: "Нарушение правил группы"),
                      ReasonCase(comment: "Группа заполнена", encoded: "Группа заполнена", text: "Группа заполнена"),
                      ReasonCase(comment: " ", encoded: "", text: "")])
    func moderationReason(reason: ReasonCase) {
        #expect(SelectModerationReason.encode(reason.code, comment: reason.comment) == reason.encoded)
        #expect(SelectModerationReason.localized(reason.encoded) == reason.text)
    }
    
    @Test("A reason without a known code shows as it is", arguments: ["Wrong city", "[age] Младше 18", "Не подходит [city]", "[city"])
    func unknownModerationReason(reason: String) {
        #expect(SelectModerationReason.localized(reason) == reason)
    }
    
    @Test("A reason quoted in Element's text of an event shows in words")
    func quotedModerationReason() {
        #expect(SelectModerationReason.localizedCodes(in: "Анна удалила Олега: [rules]") == "Анна удалила Олега: \(SL10n.screenSelectManagementRemoveReason)")
        #expect(SelectModerationReason.localizedCodes(in: "Встреча [сбор] в 19:00") == "Встреча [сбор] в 19:00")
    }
    
    @Test("«Другая причина» has a title but no code")
    func declineReasonCodes() {
        #expect(SelectDeclineReason.allCases.map(\.code) == [.city, .profile, nil])
        #expect(SelectDeclineReason.allCases.map(\.title) == ["Не подходит город", "Нет заполненного профиля", "Другая причина"])
    }
    
    @Test("The header counts the members without the bot and shows the room's cover, else the backend's")
    func header() {
        let group = SelectGroupSummary(groupID: "g", roomID: "!group:select.test", kind: .open, name: "Ужин в центре", cityID: "moscow",
                                       cover: URL(string: "mxc://select.test/cover"), memberCount: 4, myStatus: .joined)
        let model = SelectGroupManagementModel(roomProxy: makeRoom(), ownUserID: Self.ownUserID, apiClient: nil, group: group, groupRooms: nil)
        
        #expect(model.memberCount == 3)
        #expect(model.coverURL == group.cover)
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
    
    struct ReasonCase {
        var code: SelectModerationReason.Code?
        var comment = ""
        let encoded: String
        let text: String
    }
    
    private func makeRoom() -> JoinedRoomProxyMock {
        SelectTimelineFixtures.group(id: "!group:select.test", ownUserID: Self.ownUserID, ownPowerLevel: 100)
    }
    
    private func makeModel(room: JoinedRoomProxyMock? = nil) -> SelectGroupManagementModel {
        SelectGroupManagementModel(roomProxy: room ?? makeRoom(), ownUserID: Self.ownUserID, apiClient: nil, group: nil, groupRooms: nil)
    }
}
