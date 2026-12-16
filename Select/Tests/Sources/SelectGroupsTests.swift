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
    
    @Test("A failed group load keeps the catalogue's details")
    func previewLoadFailure() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.groupIdReturnValue = .failure(.network)
        let model = SelectGroupPreviewModel(summary: .knownGroup, apiClient: apiClient)
        
        await model.load()
        
        #expect(model.name == "Москва · закрытый клуб")
        #expect(model.kind == .closed)
        #expect(model.memberCount == 48)
        #expect(model.description == nil)
        #expect(model.reason == nil)
        #expect(!model.isBlocked)
    }
    
    @Test("The group shows its admin's nick once their profile loads, and without it when it can't")
    func adminNick() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.groupIdReturnValue = .success(.administered)
        let model = SelectGroupPreviewModel(summary: .knownGroup, apiClient: apiClient)
        #expect(model.adminNick == nil)
        
        apiClient.profileUserIDReturnValue = .failure(.network)
        await model.load()
        #expect(model.adminNick == nil)
        #expect(model.cityID == "dubai", "The loaded group wins over the catalogue's")
        #expect(model.cover == URL(string: "mxc://select.test/cover"))
        
        let profile = SelectContract.response(SelectProfile.self, of: .profile)
        apiClient.profileUserIDReturnValue = .success(profile)
        await model.load()
        #expect(apiClient.profileUserIDReceivedUserID == "@admin:select.test")
        #expect(model.adminNick == profile.nick)
    }
    
    @Test("A request's row says where it stands and, rejected, until when")
    func requestStatus() {
        let until = Self.now.addingTimeInterval(3600)
        func text(_ status: SelectJoinRequest.Status, rejoinAllowedAt: Date? = nil) -> String {
            SelectGroupRejoin.statusText(SelectJoinRequest(group: .knownGroup, status: status, updatedAt: Self.now, rejoinAllowedAt: rejoinAllowedAt), now: Self.now)
        }
        
        #expect(text(.knocked) == "Ждёт ответа")
        #expect(text(.invited) == "Вступаем…")
        #expect(text(.joined) == "Вы в группе")
        #expect(text(.withdrawn) == "Отозван")
        #expect(text(.rejected, rejoinAllowedAt: until).hasPrefix("Отклонён\nдо "))
        #expect(text(.rejected, rejoinAllowedAt: Self.now.addingTimeInterval(-1)) == "Отклонён")
        #expect(text(.rejected) == "Отклонён")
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
    
    @Test("Reloading the same city and search keeps the list on screen, another city shows the spinner")
    func catalogueReload() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        let model = SelectGroupsCatalogModel(apiClient: apiClient, page: .init(cityID: "moscow", query: "йога", groups: []))
        #expect(model.state == .loaded)
        #expect(model.query == "йога")
        var states: [SelectGroupsCatalogModel.State] = []
        apiClient.groupsCityIDQueryCursorLimitClosure = { _, _, _, _ in
            await MainActor.run { states.append(model.state) }
            return .success(SelectGroupPage(groups: []))
        }
        
        await model.reload(cityID: "moscow")
        await model.reload(cityID: "dubai")
        
        #expect(states == [.loaded, .loading])
    }
    
    @Test("A cancelled load keeps the list; trying again after a failure shows the spinner")
    func catalogueCancellation() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        let model = SelectGroupsCatalogModel(apiClient: apiClient, page: .init(cityID: "moscow", groups: [.knownGroup]))
        apiClient.groupsCityIDQueryCursorLimitReturnValue = .failure(.network)
        
        let cancelled = Task { await model.reload(cityID: "moscow") }
        cancelled.cancel()
        await cancelled.value
        #expect(model.state == .loaded)
        
        await model.reload(cityID: "moscow")
        #expect(model.state == .failed)
        
        var states: [SelectGroupsCatalogModel.State] = []
        apiClient.groupsCityIDQueryCursorLimitClosure = { _, _, _, _ in
            await MainActor.run { states.append(model.state) }
            return .success(SelectGroupPage(groups: []))
        }
        await model.reload(cityID: "moscow")
        #expect(states == [.loading])
    }
    
    @Test("The next page loads once the last group shows, without duplicates; a failure says so")
    func cataloguePages() async throws {
        let apiClient = SelectAPIClientMock(.existingUser)
        let model = SelectGroupsCatalogModel(apiClient: apiClient)
        await model.reload(cityID: nil)
        let first = try #require(model.groups.last)
        let notLast = SelectGroupSummary(groupID: "not-last", roomID: "!not-last", kind: .open, name: "Не последняя", cityID: "moscow", memberCount: 1, myStatus: .none)
        apiClient.groupsCityIDQueryCursorLimitReturnValue = .success(SelectGroupPage(groups: [first, SelectGroupSummary(groupID: "other", roomID: "!other", kind: .open, name: "Другая", cityID: "moscow", memberCount: 1, myStatus: .none)]))
        
        await model.loadMore(after: notLast, cityID: nil)
        #expect(model.groups.count == 1, "Only the last group loads more")
        await model.loadMore(after: first, cityID: nil)
        #expect(model.groups.map(\.groupID) == [first.groupID, "other"])
        
        apiClient.groupsCityIDQueryCursorLimitReturnValue = .failure(.network)
        await model.reload(cityID: "moscow")
        #expect(model.state == .failed)
    }
    
    @Test("Cities come by letter and the search, the chosen one is remembered for the user")
    func cities() async {
        let defaults = UserDefaults(suiteName: "SelectGroupsTests.cities") ?? .standard
        defaults.removePersistentDomain(forName: "SelectGroupsTests.cities")
        let model = SelectCitiesModel(apiClient: SelectAPIClientMock(.existingUser), userID: "@alice:select.test", userDefaults: defaults)
        #expect(model.selectedCityName == "Все города")
        
        await model.load()
        
        #expect(model.totalGroupCount == 15)
        #expect(model.names == ["moscow": "Москва", "dubai": "Дубай"])
        #expect(model.sections(matching: "").map(\.letter) == ["Д", "М"])
        #expect(model.sections(matching: "мос").flatMap(\.cities).map(\.id) == ["moscow"])
        #expect(model.myCities.map(\.id) == ["moscow", "dubai"])
        model.select("dubai")
        #expect(model.selectedCityName == "Дубай")
        #expect(SelectCitiesModel(apiClient: SelectAPIClientMock(.existingUser), userID: "@alice:select.test", userDefaults: defaults).selectedCityID == "dubai")
    }
    
    @Test("My cities reorder; a refused save keeps the old order; a failed load says so")
    func reorderCities() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.setMyCitiesClosure = { .success($0) }
        let model = SelectCitiesModel(apiClient: apiClient, userID: "@alice:select.test", persistsSelection: false)
        await model.load()
        
        await model.moveMyCities(from: [1], to: 0)
        #expect(model.myCityIDs == ["dubai", "moscow"])
        
        apiClient.setMyCitiesClosure = { _ in .failure(.network) }
        await model.moveMyCities(from: [1], to: 0)
        #expect(model.myCityIDs == ["dubai", "moscow"])
        
        apiClient.citiesReturnValue = .failure(.network)
        await model.load()
        #expect(model.hasFailed)
    }
    
    @Test("A refused group creation says so")
    func createFailure() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.createGroupReturnValue = .failure(.network)
        let rooms = GroupRoomsMock(joinedRoomIDs: [])
        let model = SelectCreateGroupModel(apiClient: apiClient, groupRooms: rooms)
        model.name = "Ужины"
        model.cityID = "moscow"
        model.description = " Встречи "
        model.coverData = Data([1])
        
        #expect(await model.create() == nil)
        #expect(model.state == .failed)
        #expect(apiClient.createGroupReceivedRequest?.description == "Встречи")
        model.dismissFailure()
        #expect(model.state == .editing)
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
    static let administered = SelectGroup(groupID: "3f6c2b1e-8d4a-4f0b-9c7e-1a2b3c4d5e6f", roomID: "!Abc123DefGhi456:select.test", kind: .closed, name: "Москва · закрытый клуб",
                                          cityID: "dubai", cover: URL(string: "mxc://select.test/cover"), memberCount: 48, myStatus: .none, adminUserID: "@admin:select.test")
    
    static func rejected(until rejoinAllowedAt: Date) -> SelectGroup {
        SelectGroup(groupID: "3f6c2b1e-8d4a-4f0b-9c7e-1a2b3c4d5e6f", roomID: "!Abc123DefGhi456:select.test", kind: .closed, name: "Москва · закрытый клуб",
                    cityID: "moscow", memberCount: 48, myStatus: .rejected, reason: "Заполните профиль", rejoinAllowedAt: rejoinAllowedAt)
    }
}

@MainActor
final class GroupRoomsMock: SelectGroupRoomsProtocol {
    let joinedRoomIDs: Set<String>
    /// What a cover becomes; `nil` for data that isn't an image.
    var media: MediaInfo?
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
        media
    }
}
