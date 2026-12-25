//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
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
    
    @Test("The app joins the new group itself when the server doesn't")
    func createWithoutServerJoin() async {
        let rooms = GroupRoomsMock(joinedRoomIDs: [])
        let model = SelectCreateGroupModel(apiClient: SelectAPIClientMock(.existingUser), groupRooms: rooms, joinCheckInterval: .zero)
        model.name = "Ужины"
        model.cityID = "moscow"
        #expect(rooms.joinedByApp.isEmpty)
        
        let roomID = await model.create()
        
        #expect(roomID == "!Abc123DefGhi456:select.test")
        #expect(rooms.joinedByApp == ["!Abc123DefGhi456:select.test"])
        #expect(model.state == .editing)
    }
    
    @Test("The group gets what the form said when it was sent, even if the name is erased while the cover uploads")
    func createWhileEditing() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        let rooms = GroupRoomsMock(joinedRoomIDs: ["!Abc123DefGhi456:select.test"])
        let model = SelectCreateGroupModel(apiClient: apiClient, groupRooms: rooms)
        model.name = "Ужины"
        model.cityID = "moscow"
        model.coverData = Data([1])
        rooms.uploadedCoverURL = .mockMXCAvatar
        rooms.onUploadCover = { model.name = "" }
        
        let roomID = await model.create()
        
        #expect(model.name.isEmpty)
        #expect(roomID != nil)
        #expect(apiClient.createGroupReceivedRequest?.name == "Ужины")
        #expect(apiClient.createGroupReceivedRequest?.cover == .mockMXCAvatar)
        #expect(model.state == .editing)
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
        // The contract example allows asking again at 2026-12-15T10:00:00Z.
        let allowedAt = Date(timeIntervalSince1970: 1_797_328_800)
        var now = allowedAt.addingTimeInterval(-1)
        let model = SelectGroupPreviewModel(summary: .knownGroup, apiClient: SelectAPIClientMock(.rejoinCooldown)) { now }
        #expect(!model.isWaitingToRejoin)
        
        await model.load()
        
        #expect(model.myStatus == .rejected)
        #expect(model.isWaitingToRejoin)
        #expect(model.rejoinText != nil)
        
        now = allowedAt
        #expect(!model.isWaitingToRejoin)
        #expect(model.rejoinText == nil)
    }
    
    @Test("A blocked group shows the time asking is possible again")
    func rejoinText() async throws {
        let apiClient = SelectAPIClientMock(.existingUser)
        let allowedAt = Self.now.addingTimeInterval(3600)
        apiClient.groupIdReturnValue = .success(.rejected(until: allowedAt))
        let model = SelectGroupPreviewModel(summary: .knownGroup, apiClient: apiClient, now: { Self.now })
        
        await model.load()
        
        #expect(model.isWaitingToRejoin)
        #expect(try #require(model.rejoinText).hasPrefix("Повторить можно после "))
        #expect(model.refusalTitle == "Заполните профиль")
    }
    
    @Test("Without a reason a declined request says so; a removed member wasn't declined, only the time is there",
          arguments: [(SelectMyGroupStatus.rejected, "Запрос отклонён"), (.removed, nil)] as [(SelectMyGroupStatus, String?)])
    func refusalWithoutReason(status: SelectMyGroupStatus, title: String?) {
        let group = SelectGroup(groupID: "g", roomID: "!g:select.test", kind: .closed, name: "Ужины", cityID: "moscow", memberCount: 4,
                                myStatus: status, rejoinAllowedAt: Self.now.addingTimeInterval(3600))
        let model = SelectGroupPreviewModel(summary: .knownGroup, apiClient: SelectAPIClientMock(.existingUser), group: group) { Self.now }
        
        #expect(model.refusalTitle == title)
        #expect(model.rejoinText != nil)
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
    
    @Test("The admin's refusal shows on the open screen, also when the backend hears of it a moment later")
    func refusalWhileOpen() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        let waiting = SelectGroup(groupID: "g", roomID: "!g:select.test", kind: .closed, name: "Ужины", cityID: "moscow", memberCount: 4, myStatus: .knocked)
        let answers = SelectAnswers([.success(waiting), .success(.rejected(until: Self.now.addingTimeInterval(3600)))])
        apiClient.groupIdClosure = { _ in await answers.next() }
        let model = SelectGroupPreviewModel(summary: .knownGroup, apiClient: apiClient) { Self.now }
        
        await model.membershipDidChange(to: .knockable)
        
        #expect(apiClient.groupIdCallsCount == 2)
        #expect(model.myStatus == .rejected)
        #expect(model.isWaitingToRejoin)
    }
    
    @Test("A waiting request is asked about until the refusal, which shows although upstream stays at .knocked")
    func waitForRefusal() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        let waiting = SelectGroup(groupID: "g", roomID: "!g:select.test", kind: .closed, name: "Ужины", cityID: "moscow", memberCount: 4, myStatus: .knocked)
        let answers = SelectAnswers([.success(waiting), .failure(.network), .success(.rejected(until: Self.now.addingTimeInterval(3600)))])
        apiClient.groupIdClosure = { _ in await answers.next() }
        let model = SelectGroupPreviewModel(summary: .knownGroup, apiClient: apiClient) { Self.now }
        
        await model.waitForAnswer(interval: .milliseconds(10))
        
        #expect(apiClient.groupIdCallsCount == 3)
        #expect(model.rejoinText != nil)
    }
    
    @Test("Leaving the screen stops asking about the request")
    func waitCancelled() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        let model = SelectGroupPreviewModel(summary: .knownGroup, apiClient: apiClient)
        
        let waiting = Task { await model.waitForAnswer() }
        waiting.cancel()
        await waiting.value
        
        #expect(apiClient.groupIdCallsCount == 0)
    }
    
    @Test("A request that waits is asked for once")
    func requestWhileOpen() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.groupIdReturnValue = .success(SelectGroup(groupID: "g", roomID: "!g:select.test", kind: .closed, name: "Ужины", cityID: "moscow", memberCount: 4, myStatus: .knocked))
        
        await SelectGroupPreviewModel(summary: .knownGroup, apiClient: apiClient).membershipDidChange(to: .knocked)
        
        #expect(apiClient.groupIdCallsCount == 1)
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
        #expect(!model.isWaitingToRejoin)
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
        #expect(model.adminName == "@\(profile.nick)")
    }
    
    @Test("The admin shows by name and photo, without asking for the nick")
    func adminName() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.groupIdReturnValue = .success(.administered)
        let clientProxy = ClientProxyMock(.init())
        clientProxy.profileForClosure = { .success(UserProfile(userID: $0, displayName: "Екатерина Соколова", avatarURL: .mockMXCUserAvatar)) }
        let model = SelectGroupPreviewModel(summary: .knownGroup, apiClient: apiClient, userProfiles: SelectUserProfiles(clientProxy: clientProxy))
        #expect(model.adminName == nil)
        
        await model.load()
        
        #expect(clientProxy.profileForReceivedUserID == "@admin:select.test")
        #expect(model.adminName == "Екатерина Соколова")
        #expect(model.adminAvatarURL == .mockMXCUserAvatar)
        #expect(apiClient.profileUserIDCallsCount == 0)
    }
    
    @Test("A request's row says where it stands and, rejected, until when")
    func requestStatus() {
        let until = Self.now.addingTimeInterval(3600)
        func text(_ status: SelectJoinRequest.Status, reason: String? = nil, rejoinAllowedAt: Date? = nil) -> String {
            SelectGroupRejoin.statusText(SelectJoinRequest(group: .knownGroup, status: status, reason: reason, updatedAt: Self.now, rejoinAllowedAt: rejoinAllowedAt), now: Self.now)
        }
        
        #expect(text(.knocked) == "Ждёт ответа")
        #expect(text(.invited) == "Вступаем…")
        #expect(text(.joined) == "Вы в группе")
        #expect(text(.withdrawn) == "Отозван")
        #expect(text(.rejected, rejoinAllowedAt: until).hasPrefix("Отклонён, снова после "))
        #expect(text(.rejected, reason: "[profile]", rejoinAllowedAt: until).hasPrefix("Отклонён. Нет заполненного профиля\nСнова после "))
        #expect(text(.rejected, reason: "[profile]") == "Отклонён. Нет заполненного профиля")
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
        
        await model.loadMore(after: notLast)
        #expect(model.groups.count == 1, "Only the last group loads more")
        await model.loadMore(after: first)
        #expect(model.groups.map(\.groupID) == [first.groupID, "other"])
        
        apiClient.groupsCityIDQueryCursorLimitReturnValue = .failure(.network)
        await model.reload(cityID: "moscow")
        #expect(model.state == .failed)
    }
    
    @Test("A page of the old search that comes after the new list isn't added to it")
    func catalogueStalePage() async {
        func group(_ id: String) -> SelectGroupSummary {
            SelectGroupSummary(groupID: id, roomID: "!\(id)", kind: .open, name: id, cityID: "moscow", memberCount: 1, myStatus: .none)
        }
        let apiClient = SelectAPIClientMock(.existingUser)
        let model = SelectGroupsCatalogModel(apiClient: apiClient)
        apiClient.groupsCityIDQueryCursorLimitClosure = { [model] _, query, cursor, _ in
            if cursor == nil {
                return .success(SelectGroupPage(groups: [group(query ?? "all")], nextCursor: "next"))
            }
            // The user searches while the page is on its way.
            model.query = "йога"
            await model.reload(cityID: "dubai")
            return .success(SelectGroupPage(groups: [group("old page")]))
        }
        await model.reload(cityID: "moscow")
        #expect(model.groups.map(\.groupID) == ["all"])
        
        await model.loadMore(after: group("all"))
        
        #expect(model.groups.map(\.groupID) == ["йога"])
    }
    
    @Test("The next page is asked for with the search of the list, not with the one being typed")
    func catalogueNextPageQuery() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.groupsCityIDQueryCursorLimitReturnValue = .success(SelectGroupPage(groups: [.knownGroup], nextCursor: "next"))
        let model = SelectGroupsCatalogModel(apiClient: apiClient)
        await model.reload(cityID: "moscow")
        model.query = "йога"
        
        await model.loadMore(after: .knownGroup)
        
        #expect(apiClient.groupsCityIDQueryCursorLimitReceivedArguments?.cursor == "next")
        #expect(apiClient.groupsCityIDQueryCursorLimitReceivedArguments?.cityID == "moscow")
        #expect(apiClient.groupsCityIDQueryCursorLimitReceivedArguments?.query == nil)
    }
    
    @Test("Cities come by letter and the search, the chosen one is remembered for the user")
    func cities() async throws {
        let defaults = try makeUserDefaults()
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
    
    @Test("The city chosen in one list reaches the other when it loads; a city the backend doesn't have filters nothing")
    func sharedCity() async throws {
        let defaults = try makeUserDefaults()
        let chats = SelectCitiesModel(apiClient: SelectAPIClientMock(.existingUser), userID: "@alice:select.test", userDefaults: defaults)
        let groups = SelectCitiesModel(apiClient: SelectAPIClientMock(.existingUser), userID: "@alice:select.test", userDefaults: defaults)
        
        chats.select("dubai")
        #expect(chats.filterCityID == nil, "The cities aren't loaded: the name isn't known yet")
        #expect(!chats.isFilterReady, "The catalogue waits for the cities")
        #expect(groups.isFilterReady)
        #expect(groups.selectedCityID == nil)
        
        await chats.load()
        await groups.load()
        #expect(chats.filterCityID == "dubai")
        #expect(groups.filterCityID == "dubai")
        
        groups.select("closed-city")
        #expect(groups.selectedCityName == "Все города")
        #expect(groups.filterCityID == nil)
        #expect(groups.isFilterReady)
    }
    
    @Test("Without the cities the chosen one filters nothing, and the catalogue doesn't wait for them")
    func citiesFailure() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.citiesReturnValue = .failure(.network)
        let model = SelectCitiesModel(apiClient: apiClient, userID: "@alice:select.test", persistsSelection: false)
        model.select("dubai")
        #expect(!model.isFilterReady)
        
        await model.load()
        #expect(model.isFilterReady)
        #expect(model.filterCityID == nil)
        #expect(!model.isFilterCityEmpty)
    }
    
    @Test("«Ё» comes after «Е», not before «А»; the search keeps the sections")
    func cityLetters() {
        let cities = ["Ёлкино", "Анапа", "Ереван", "Абу-Даби", "Жуковский"].map { SelectCity(id: $0, name: $0, groupCount: 1) }
        let model = SelectCitiesModel(apiClient: SelectAPIClientMock(.existingUser), userID: "@alice:select.test", persistsSelection: false, cities: cities)
        
        #expect(model.sections(matching: "").map(\.letter) == ["А", "Е", "Ё", "Ж"])
        #expect(model.sections(matching: "").first?.cities.map(\.name) == ["Абу-Даби", "Анапа"])
        #expect(model.sections(matching: " ан ").map(\.letter) == ["А", "Е"])
    }
    
    @Test("A load cancelled with its screen isn't a failure")
    func citiesCancellation() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.citiesReturnValue = .failure(.network)
        let model = SelectCitiesModel(apiClient: apiClient, userID: "@alice:select.test", persistsSelection: false)
        
        let cancelled = Task { await model.load() }
        cancelled.cancel()
        await cancelled.value
        #expect(!model.hasFailed)
        
        await model.load()
        #expect(model.hasFailed)
    }
    
    @Test("A city is empty by the number of its groups, whatever chats the user has")
    func emptyCity() {
        let model = SelectCitiesModel(apiClient: SelectAPIClientMock(.existingUser), userID: "@alice:select.test", persistsSelection: false,
                                      cities: [SelectCity(id: "moscow", name: "Москва", groupCount: 12), SelectCity(id: "dubai", name: "Дубай", groupCount: 0)])
        #expect(!model.isFilterCityEmpty, "All the cities")
        model.select("moscow")
        #expect(!model.isFilterCityEmpty)
        model.select("dubai")
        #expect(model.isFilterCityEmpty)
    }
    
    @Test("My cities reorder; a refused save keeps the old order; a failed load says so")
    func reorderCities() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.setMyCitiesClosure = { .success($0) }
        let model = SelectCitiesModel(apiClient: apiClient, userID: "@alice:select.test", persistsSelection: false)
        await model.load()
        
        await model.moveMyCities(from: [1], to: 0).value
        #expect(model.myCityIDs == ["dubai", "moscow"])
        
        apiClient.setMyCitiesClosure = { _ in .failure(.network) }
        await model.moveMyCities(from: [1], to: 0).value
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
        
        await model.toggleMine("dubai").value
        #expect(model.myCityIDs == ["moscow"])
        await model.toggleMine("tbilisi").value
        #expect(model.myCityIDs == ["moscow", "tbilisi"])
        #expect(apiClient.setMyCitiesReceivedCityIDs == ["moscow", "tbilisi"])
    }
    
    @Test("Of the stars tapped during a save only the last list is sent after it, and the first answer doesn't replace it")
    func myCitiesQuickTaps() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        let model = SelectCitiesModel(apiClient: apiClient, userID: "@alice:select.test", persistsSelection: false)
        await model.load()
        var shownDuringSaves: [[String]] = []
        apiClient.setMyCitiesClosure = { [model] cityIDs in
            if cityIDs == ["moscow"] {
                model.toggleMine("tbilisi")
                model.toggleMine("london")
            }
            shownDuringSaves.append(model.myCityIDs)
            return .success(cityIDs)
        }
        
        await model.toggleMine("dubai").value
        
        #expect(shownDuringSaves == [["moscow", "tbilisi", "london"], ["moscow", "tbilisi", "london"]])
        #expect(apiClient.setMyCitiesReceivedInvocations == [["moscow"], ["moscow", "tbilisi", "london"]])
        #expect(model.myCityIDs == ["moscow", "tbilisi", "london"])
    }
    
    @Test("When the last of the quick changes is refused, the list the server confirmed comes back")
    func myCitiesQuickTapsFailure() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        let model = SelectCitiesModel(apiClient: apiClient, userID: "@alice:select.test", persistsSelection: false)
        await model.load()
        apiClient.setMyCitiesClosure = { [model] cityIDs in
            guard cityIDs == ["moscow"] else { return .failure(.network) }
            model.toggleMine("tbilisi")
            return .success(cityIDs)
        }
        
        await model.toggleMine("dubai").value
        
        #expect(apiClient.setMyCitiesReceivedInvocations == [["moscow"], ["moscow", "tbilisi"]])
        #expect(model.myCityIDs == ["moscow"])
    }
    
    @Test("A load that started before a change doesn't bring the old cities back")
    func myCitiesLateLoad() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.setMyCitiesClosure = { .success($0) }
        let model = SelectCitiesModel(apiClient: apiClient, userID: "@alice:select.test", persistsSelection: false)
        await model.load()
        apiClient.myCitiesClosure = { [model] in
            await model.toggleMine("dubai").value
            return .success(["moscow", "dubai"])
        }
        
        await model.load()
        
        #expect(model.myCityIDs == ["moscow"])
    }
    
    // MARK: - Helpers
    
    /// An empty domain of its own for the test.
    private func makeUserDefaults() throws -> UserDefaults {
        let suiteName = "SelectGroupsTests.cities"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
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

/// The backend's answers to the same question, one after another.
private actor SelectAnswers {
    private var answers: [Result<SelectGroup, SelectAPIError>]
    
    init(_ answers: [Result<SelectGroup, SelectAPIError>]) {
        self.answers = answers
    }
    
    func next() -> Result<SelectGroup, SelectAPIError> {
        answers.removeFirst()
    }
}

@MainActor
final class GroupRoomsMock: SelectGroupRoomsProtocol {
    /// The join requests of `observeJoinRequests`, by room ID.
    var joinRequests: [String: CurrentValueSubject<[KnockRequestProxyProtocol], Never>] = [:]
    private(set) var requestedRoomIDs: [String] = []
    private(set) var followedRoomIDs: [String] = []
    let joinedRoomIDs: Set<String>
    /// What a cover becomes; `nil` for data that isn't an image.
    var media: MediaInfo?
    /// The rooms of `room(_:)`, by ID.
    var rooms: [String: JoinedRoomProxyProtocol] = [:]
    private(set) var joinedByApp: [String] = []
    var uploadedCoverURL: URL?
    /// Runs while a cover uploads.
    var onUploadCover: () -> Void = { }
    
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
        onUploadCover()
        return uploadedCoverURL
    }
    
    func room(_ roomID: String) async -> JoinedRoomProxyProtocol? {
        requestedRoomIDs.append(roomID)
        return rooms[roomID]
    }
    
    func observeJoinRequests(_ roomID: String, onUpdate: @escaping ([KnockRequestProxyProtocol]) -> Void) -> AnyCancellable {
        followedRoomIDs.append(roomID)
        return joinRequests[roomID]?.sink(receiveValue: onUpdate) ?? AnyCancellable { }
    }
    
    func coverMedia(_ imageData: Data) async -> MediaInfo? {
        media
    }
}
