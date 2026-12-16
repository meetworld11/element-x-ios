//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// The groups of the Select UI scenarios: a Moscow catalogue with every status, and the Matrix side of joining,
/// asking and leaving.
@MainActor
enum SelectGroupFixtures {
    static let openGroup = summary("open", name: "Москва — книжный клуб", kind: .open, status: .none, description: "Обсуждаем книги и встречаемся раз в месяц")
    static let closedGroup = summary("closed", name: "Ужины в центре", kind: .closed, status: .none, description: "Ужины и встречи в центре Москвы")
    static let rejectedGroup = summary("rejected", name: "Москва — утренние прогулки", kind: .closed, status: .rejected, description: "Прогулки в парках по выходным")
    static let joinedGroup = summary("joined", name: "Москва — общий чат", kind: .open, status: .joined, description: "Открытый чат для тех, кто живёт в Москве")
    static let dubaiGroup = summary("dubai", name: "Дубай — выходные", kind: .open, status: .none, description: "Пляж, ужины и прогулки", cityID: "dubai")
    
    static let catalogue = [joinedGroup, openGroup, closedGroup, rejectedGroup, dubaiGroup]
    
    /// The catalogue of the Figma frame, with covers, for previews.
    static let figmaCatalogue = [
        summary("joined", name: "Москва — общий чат", kind: .open, status: .joined, description: "Открытый чат для тех, кто живёт в Москве", cover: .mockMXCImage, memberCount: 1548),
        summary("closed", name: "Ужины в центре", kind: .closed, status: .knocked, description: "Ужины и встречи в центре Москвы, бронируем вместе", cover: .mockMXCAvatar, memberCount: 214),
        summary("rejected", name: "Санкт-Петербург — выходные", kind: .closed, status: .rejected, description: "Прогулки, концерты и ужины по выходным", cityID: "spb", memberCount: 327),
        summary("walks", name: "Москва — утренние прогулки", kind: .closed, status: .none, description: "Прогулки в парках по выходным, кофе после", memberCount: 88),
        summary("open", name: "Москва — книжный клуб", kind: .open, status: .none, description: "Обсуждаем книги и встречаемся раз в месяц", memberCount: 402)
    ]
    
    /// The cities of the Figma frame «Выбор города».
    static let figmaCities = [("moscow", "Москва", 12), ("spb", "Санкт-Петербург", 7), ("london", "Лондон", 5), ("frankfurt", "Франкфурт", 1),
                              ("abu-dhabi", "Абу-Даби", 3), ("dubai", "Дубай", 4)].map { SelectCity(id: $0.0, name: $0.1, groupCount: $0.2) }
    
    /// The room of the Figma frame «Управление группой», run by `@alice:select.test`.
    static func managedRoom(hasRequests: Bool) -> JoinedRoomProxyMock {
        let members = [("alice", "Алиса Орлова", 100), ("sergey", "Сергей Ковалёв", 50), ("dmitry", "Дмитрий Орлов", 50), ("elena", "Елена Крылова", 0), ("maria", "Мария Волкова", 0)].map {
            RoomMemberProxyMock(with: .init(userID: "@\($0.0):select.test", displayName: $0.1, membership: .join, powerLevel: .init(value: $0.2)))
        }
        let requests = [KnockRequestProxyMock(.init(eventID: "$1", userID: "@anna:select.test", displayName: "Анна Беляева", timestamp: "10 мин назад",
                                                    reason: "Живу в центре, по пятницам ищу компанию для ужинов")),
                        KnockRequestProxyMock(.init(eventID: "$2", userID: "@igor:select.test", displayName: "Игорь Смирнов", timestamp: "1 ч назад",
                                                    reason: "Переехал в Москву в сентябре, знакомлюсь с людьми"))]
        return JoinedRoomProxyMock(.init(id: closedGroup.roomID, name: "Ужины в центре", avatarURL: .mockMXCAvatar, members: members,
                                         knockRequestsState: .loaded(hasRequests ? requests : []), ownUserID: "@alice:select.test"))
    }
    
    /// Loaded cities for previews; `selectedCityID` isn't stored.
    static func citiesModel(apiClient: SelectAPIClientMock, selectedCityID: String? = nil) -> SelectCitiesModel {
        let myCityIDs = ["moscow", "spb", "london"]
        apiClient.citiesReturnValue = .success(figmaCities)
        apiClient.myCitiesReturnValue = .success(myCityIDs)
        let model = SelectCitiesModel(apiClient: apiClient, userID: "@alice:select.test", persistsSelection: false, cities: figmaCities, myCityIDs: myCityIDs)
        model.select(selectedCityID)
        return model
    }
    
    /// Answers the catalogue, the groups and my requests; `knocked` holds the groups asked for in the scenario.
    static func install(on apiClient: SelectAPIClientMock, knocked: SelectRoomIDSet) {
        apiClient.groupsCityIDQueryCursorLimitClosure = { cityID, query, _, _ in
            let groups = catalogue.filter { group in
                (cityID == nil || group.cityID == cityID) && (query.map { group.name.localizedStandardContains($0) } ?? true)
            }
            return .success(SelectGroupPage(groups: groups))
        }
        apiClient.groupIdClosure = { groupID in
            guard let group = catalogue.first(where: { $0.groupID == groupID }) else {
                return .failure(.invalidResponse)
            }
            let isRejected = group.groupID == rejectedGroup.groupID
            let isKnocked = await knocked.contains(group.roomID)
            return .success(SelectGroup(groupID: group.groupID, roomID: group.roomID, kind: group.kind, name: group.name, cityID: group.cityID,
                                        description: group.description, memberCount: group.memberCount,
                                        myStatus: isKnocked ? .knocked : group.myStatus,
                                        reason: isRejected ? "Заполните профиль" : nil,
                                        rejoinAllowedAt: isRejected ? .now.addingTimeInterval(20 * 3600) : nil))
        }
        apiClient.myRequestsClosure = {
            var requests: [SelectJoinRequest] = []
            for group in catalogue where await knocked.contains(group.roomID) {
                requests.append(SelectJoinRequest(group: group, status: .knocked, updatedAt: .now))
            }
            return .success(requests)
        }
    }
    
    /// The rooms: a group the user is in, joinable and knockable previews, joins and knocks that take effect.
    static func install(on clientProxy: ClientProxyMock, ownUserID: String, ownPowerLevel: Int = 0, knocked: SelectRoomIDSet, joined: SelectRoomIDSet) {
        clientProxy.roomForIdentifierClosure = { roomID in
            let isJoined = await joined.contains(roomID)
            if roomID == joinedGroup.roomID || isJoined {
                let room = SelectTimelineFixtures.group(id: roomID, ownUserID: ownUserID, ownPowerLevel: ownPowerLevel)
                room.leaveRoomReturnValue = .success(())
                return .joined(room)
            }
            if await knocked.contains(roomID) {
                return .knocked(KnockedRoomProxyMock(.init(id: roomID, name: catalogue.first { $0.roomID == roomID }?.name)))
            }
            return nil
        }
        clientProxy.roomPreviewForIdentifierViaClosure = { roomID, _ in
            let group = catalogue.first { $0.roomID == roomID }
            // The alias carries the room ID: the join screen joins and knocks by alias.
            let preview = RoomPreviewProxyMock(.init(roomID: roomID, canonicalAlias: "#\(roomID)", name: group?.name ?? "", topic: group?.description,
                                                     avatarURL: "", numJoinedMembers: UInt64(group?.memberCount ?? 0),
                                                     numActiveMembers: UInt64(group?.memberCount ?? 0), membership: nil,
                                                     joinRule: group?.kind == .closed ? .knock : .public))
            return .success(preview)
        }
        clientProxy.joinRoomAliasClosure = { alias in
            await joined.insert(String(alias.dropFirst()))
            return .success(())
        }
        clientProxy.knockRoomAliasMessageClosure = { alias, _ in
            await knocked.insert(String(alias.dropFirst()))
            return .success(())
        }
        clientProxy.joinRoomViaClosure = { roomID, _ in
            await joined.insert(roomID)
            return .success(())
        }
        clientProxy.knockRoomViaMessageClosure = { roomID, _, _ in
            await knocked.insert(roomID)
            return .success(())
        }
    }
    
    private static func summary(_ id: String, name: String, kind: SelectGroupKind, status: SelectMyGroupStatus,
                                description: String, cityID: String = "moscow", cover: URL? = nil, memberCount: Int = 128) -> SelectGroupSummary {
        SelectGroupSummary(groupID: id, roomID: "!\(id):select.test", kind: kind, name: name, cityID: cityID,
                           description: description, cover: cover, memberCount: memberCount, myStatus: status)
    }
}

/// The rooms a scenario joined or asked for, shared by the mock closures.
actor SelectRoomIDSet {
    private var roomIDs: Set<String> = []
    
    func contains(_ roomID: String) -> Bool {
        roomIDs.contains(roomID)
    }
    
    func insert(_ roomID: String) {
        roomIDs.insert(roomID)
    }
}
