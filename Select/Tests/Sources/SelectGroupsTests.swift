//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Foundation
import Testing

struct SelectGroupsTests {
    static let now = Date(timeIntervalSince1970: 1_800_000_000)
    
    // MARK: - Creating (AC-C17)
    
    @Test("The type picked is the request's kind; the request has no encryption or visibility fields", arguments: [SelectGroupKind.open, .closed])
    func createRequest(kind: SelectGroupKind) throws {
        let model = SelectCreateGroupModel(apiClient: SelectAPIClientMock(.existingUser), groupRooms: nil)
        model.name = "  Ужины в центре "
        model.cityID = "moscow"
        model.kind = kind
        
        let request = try #require(model.makeRequest(cover: URL(string: "mxc://select.test/cover")))
        
        #expect(request == SelectCreateGroupRequest(kind: kind, name: "Ужины в центре", cityID: "moscow", description: nil, cover: URL(string: "mxc://select.test/cover")))
        let json = try JSONSerialization.jsonObject(with: SelectAPICoding.makeEncoder().encode(request)) as? [String: Any]
        #expect(Set(json?.keys ?? [:].keys) == ["kind", "name", "cityId", "cover"])
    }
    
    @Test("The contract's create examples decode as the request", arguments: ["open", "closed"])
    func createContract(example: String) throws {
        let json = try #require(SelectContract.operation(.createGroup).requestExamples.first { $0.name == example }?.json)
        let request = try SelectAPICoding.makeDecoder().decode(SelectCreateGroupRequest.self, from: Data(json.utf8))
        #expect(request.kind.rawValue == example)
    }
    
    @Test("Creating answers the room of the new group once the server joined the admin")
    func create() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        let rooms = GroupRoomsMock(joinedRoomIDs: ["!Abc123DefGhi456:select.test"])
        let model = SelectCreateGroupModel(apiClient: apiClient, groupRooms: rooms)
        model.name = "Ужины"
        model.cityID = "moscow"
        #expect(model.canCreate)
        
        let roomID = await model.create()
        
        #expect(roomID == "!Abc123DefGhi456:select.test")
        #expect(apiClient.createGroupReceivedRequest?.kind == .open)
        #expect(rooms.joinedByApp.isEmpty)
    }
    
    @Test("No name or no city, no group")
    func createIncomplete() {
        let model = SelectCreateGroupModel(apiClient: SelectAPIClientMock(.existingUser), groupRooms: nil)
        model.name = "Ужины"
        #expect(!model.canCreate)
        model.cityID = "moscow"
        model.name = "  "
        #expect(!model.canCreate)
    }
    
    // MARK: - Before joining (AC-C18)
    
    @Test("A rejected user can't ask or join before rejoinAllowedAt, and sees when they can")
    func rejoinCooldown() async {
        let model = SelectGroupPreviewModel(summary: .knownGroup, apiClient: SelectAPIClientMock(.rejoinCooldown), now: { Self.now })
        #expect(!model.isBlocked)
        
        await model.load()
        
        // The contract example allows asking again at 2026-12-15T10:00:00Z, after `now`.
        #expect(model.myStatus == .rejected)
        #expect(model.isBlocked == (Date(timeIntervalSince1970: 1_797_328_800) > Self.now))
        let later = SelectGroupPreviewModel(summary: .knownGroup, apiClient: SelectAPIClientMock(.rejoinCooldown), now: { .distantFuture })
        await later.load()
        #expect(!later.isBlocked)
        #expect(later.rejoinText == nil)
    }
    
    @Test("A blocked group shows the time asking is possible again")
    func rejoinText() async throws {
        let apiClient = SelectAPIClientMock(.existingUser)
        let allowedAt = Self.now.addingTimeInterval(3600)
        apiClient.groupIdReturnValue = .success(.rejected(until: allowedAt))
        let model = SelectGroupPreviewModel(summary: .knownGroup, apiClient: apiClient, now: { Self.now })
        
        await model.load()
        
        #expect(model.isBlocked)
        #expect(try #require(model.rejoinText) == SelectGroupRejoin.againText(allowedAt))
        #expect(model.reason == "Заполните профиль")
    }
    
    @Test("A join the upstream view model refuses (.forbidden) or leaves unchanged asks the backend again",
          arguments: [JoinRoomScreenMode.forbidden, .joinable])
    func refreshAfterJoin(modeAfter: JoinRoomScreenMode) async {
        let apiClient = SelectAPIClientMock(.existingUser)
        let model = SelectGroupPreviewModel(summary: .knownGroup, apiClient: apiClient)
        #expect(apiClient.groupIdCallsCount == 0)
        
        await model.didSendJoinAction(modeBefore: .joinable) { modeAfter }
        
        #expect(apiClient.groupIdCallsCount == 1)
    }
    
    @Test("A join that moved on doesn't ask the backend")
    func noRefreshAfterJoin() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        let model = SelectGroupPreviewModel(summary: .knownGroup, apiClient: apiClient)
        
        await model.didSendJoinAction(modeBefore: .knockable) { .knocked }
        
        #expect(apiClient.groupIdCallsCount == 0)
    }
    
    // MARK: - Catalogue
    
    @Test("The card's button follows the user's status and the group type")
    func cardStatus() {
        #expect(SelectGroupSummary.knownGroup.with(status: .joined).cardStatus == .open)
        #expect(SelectGroupSummary.knownGroup.with(status: .knocked).cardStatus == .requested)
        #expect(SelectGroupSummary.knownGroup.with(status: .rejected).cardStatus == .rejected)
        #expect(SelectGroupSummary.knownGroup.with(status: .none).cardStatus == .request)
        #expect(SelectGroupSummary.knownGroup.with(status: .none, kind: .open).cardStatus == .join)
    }
    
    @Test("The catalogue loads the chosen city's groups with the search")
    func catalogue() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        let model = SelectGroupsCatalogModel(apiClient: apiClient)
        model.query = " клуб "
        
        await model.reload(cityID: "moscow")
        
        #expect(model.state == .loaded)
        #expect(model.groups.map(\.name) == ["Москва · закрытый клуб"])
        #expect(apiClient.groupsCityIDQueryCursorLimitReceivedArguments?.cityID == "moscow")
        #expect(apiClient.groupsCityIDQueryCursorLimitReceivedArguments?.query == "клуб")
    }
    
    @Test("A star adds the city to my cities and takes it out, saved on the backend")
    func myCities() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.setMyCitiesClosure = { .success($0) }
        let model = SelectCitiesModel(apiClient: apiClient, userID: "@alice:select.test", persistsSelection: false)
        await model.load()
        #expect(model.myCityIDs == ["moscow", "dubai"])
        
        await model.toggleMine("dubai")
        #expect(model.myCityIDs == ["moscow"])
        await model.toggleMine("tbilisi")
        #expect(model.myCityIDs == ["moscow", "tbilisi"])
        #expect(apiClient.setMyCitiesReceivedCityIDs == ["moscow", "tbilisi"])
    }
}

private extension SelectGroupSummary {
    static let knownGroup = SelectGroupSummary(groupID: "3f6c2b1e-8d4a-4f0b-9c7e-1a2b3c4d5e6f", roomID: "!Abc123DefGhi456:select.test", kind: .closed,
                                               name: "Москва · закрытый клуб", cityID: "moscow", memberCount: 48, myStatus: .none)
    
    func with(status: SelectMyGroupStatus, kind: SelectGroupKind? = nil) -> SelectGroupSummary {
        SelectGroupSummary(groupID: groupID, roomID: roomID, kind: kind ?? self.kind, name: name, cityID: cityID, memberCount: memberCount, myStatus: status)
    }
}

private extension SelectGroup {
    static func rejected(until rejoinAllowedAt: Date) -> SelectGroup {
        SelectGroup(groupID: "3f6c2b1e-8d4a-4f0b-9c7e-1a2b3c4d5e6f", roomID: "!Abc123DefGhi456:select.test", kind: .closed, name: "Москва · закрытый клуб",
                    cityID: "moscow", memberCount: 48, myStatus: .rejected, reason: "Заполните профиль", rejoinAllowedAt: rejoinAllowedAt)
    }
}

@MainActor
private final class GroupRoomsMock: SelectGroupRoomsProtocol {
    let joinedRoomIDs: Set<String>
    private(set) var joinedByApp: [String] = []
    
    init(joinedRoomIDs: Set<String>) {
        self.joinedRoomIDs = joinedRoomIDs
    }
    
    func isJoined(_ roomID: String) async -> Bool {
        joinedRoomIDs.contains(roomID)
    }
    
    func join(_ roomID: String) async -> Bool {
        joinedByApp.append(roomID)
        return true
    }
    
    func uploadCover(_ imageData: Data) async -> URL? {
        nil
    }
    
    func room(_ roomID: String) async -> JoinedRoomProxyProtocol? {
        nil
    }
    
    func coverMedia(_ imageData: Data) async -> MediaInfo? {
        nil
    }
}
