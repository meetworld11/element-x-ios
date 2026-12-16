//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Foundation
import Testing

struct SelectManagementTests {
    @Test("A new city gets a Latin ID from its name", arguments: [("Санкт-Петербург", "sankt-peterburg"), ("Тбилиси", "tbilisi"), ("New York", "new-york")])
    func cityID(name: String, id: String) {
        #expect(SelectManagementModel.cityID(for: name) == id)
    }
    
    @Test("Users load with the search and the role filter; a role change replaces the user")
    func users() async throws {
        let apiClient = SelectAPIClientMock(.existingUser)
        let model = SelectManagementModel(apiClient: apiClient)
        model.userQuery = " anna "
        model.roleFilter = .model
        
        await model.loadUsers()
        
        #expect(apiClient.adminUsersQueryRoleStatusCursorLimitReceivedArguments?.query == "anna")
        #expect(apiClient.adminUsersQueryRoleStatusCursorLimitReceivedArguments?.role == .model)
        let user = try #require(model.users.first)
        apiClient.adminSetUserRoleUserIDRoleClosure = { userID, role in
            .success(SelectAdminUser(userID: userID, nick: user.nick, phone: user.phone, cityID: user.cityID,
                                     role: SelectPlatformRole(rawValue: role.rawValue) ?? .model, status: .active, createdAt: user.createdAt))
        }
        
        await model.setRole(.admin, of: user)
        
        #expect(model.users.first?.role == .admin)
    }
    
    @Test("Blocking from a complaint blocks the target, then resolves the complaint")
    func resolveByBlocking() async throws {
        let apiClient = SelectAPIClientMock(.existingUser)
        let model = SelectManagementModel(apiClient: apiClient)
        await model.loadComplaints()
        let complaint = try #require(model.complaints.first)
        #expect(model.newComplaintCount == 1)
        apiClient.adminUpdateComplaintIdStatusResolutionReturnValue = .success(SelectContract.response(SelectComplaint.self, of: .adminUpdateComplaint).resolved)
        
        await model.resolve(complaint, resolution: "blocked", blocksTarget: true)
        
        #expect(apiClient.adminBlockUserIdReasonReceivedArguments?.id == complaint.targetUserID)
        #expect(apiClient.adminUpdateComplaintIdStatusResolutionReceivedArguments?.status == .resolved)
        #expect(model.newComplaintCount == 0)
    }
}

extension SelectManagementTests {
    @Test("Blocking and unblocking replace the user; a refusal says so")
    func blocking() async throws {
        let apiClient = SelectAPIClientMock(.existingUser)
        let model = SelectManagementModel(apiClient: apiClient)
        await model.loadUsers()
        let user = try #require(model.users.first)
        apiClient.adminBlockUserIdReasonClosure = { id, reason in
            .success(SelectAdminUser(userID: id, nick: user.nick, role: user.role, status: .blocked, blockedReason: reason, createdAt: user.createdAt))
        }
        
        await model.block(user, reason: "Спам")
        #expect(apiClient.adminBlockUserIdReasonReceivedArguments?.reason == "Спам")
        #expect(model.users.first?.status == .blocked)
        await model.unblock(user)
        #expect(apiClient.adminUnblockUserIdCallsCount == 1)
        
        apiClient.adminUsersQueryRoleStatusCursorLimitReturnValue = .failure(.network)
        await model.loadUsers()
        #expect(model.hasFailed)
    }
    
    @Test("The dashboard, the audit log and a complaint's details load")
    func dashboard() async {
        let model = SelectManagementModel(apiClient: SelectAPIClientMock(.existingUser))
        
        await model.loadDashboard()
        
        #expect(model.auditEntries.map(\.action) == ["user.block"])
        #expect(model.newComplaintCount == 1)
        #expect(model.cityName("moscow") == "Москва")
        #expect(model.cityName(nil) == nil)
    }
    
    @Test("A complaint's messages load once")
    func complaintDetails() async throws {
        let apiClient = SelectAPIClientMock(.existingUser)
        let model = SelectManagementModel(apiClient: apiClient)
        await model.loadComplaints()
        let complaintID = try #require(model.complaints.first?.complaintID)
        
        await model.loadDetails(of: complaintID)
        await model.loadDetails(of: complaintID)
        
        #expect(model.complaintDetails[complaintID]?.messages.count == 1)
        #expect(apiClient.adminComplaintIdCallsCount == 1)
    }
    
    @Test("People show by nick once the backend gives it, by user ID before and when it can't")
    func nicks() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.adminUserIdClosure = { id in
            id == "@gone:select.test" ? .failure(.network) : .success(SelectAdminUser(userID: id, nick: "olga_sokol", role: .admin, status: .active, createdAt: .now))
        }
        let model = SelectManagementModel(apiClient: apiClient)
        #expect(model.name(of: "@olga:select.test") == "@olga:select.test")
        
        await model.loadNicks(["@olga:select.test", "@gone:select.test", "room"])
        await model.loadNicks(["@olga:select.test"])
        
        #expect(model.name(of: "@olga:select.test") == "@olga_sokol")
        #expect(model.name(of: "@gone:select.test") == "@gone:select.test")
        #expect(apiClient.adminUserIdCallsCount == 2, "Only people, each once")
        
        await model.loadNicks(["@gone:select.test"])
        #expect(apiClient.adminUserIdCallsCount == 3, "Again after a network failure")
    }
    
    @Test("An audit entry says what happened to whom", arguments: [
        ("user.role", "@olga:select.test", "Роль «Админ» выдана: @olga_sokol"),
        ("user.block", "@denis:select.test", "Пользователь заблокирован: @denis:select.test"),
        ("city.create", "moscow", "Город добавлен: Москва"),
        ("city.update", "kazan", "Город изменён: kazan"),
        ("group.create", "!room:select.test", "Группа создана"),
        ("something.new", "", "something.new")
    ])
    func auditText(action: String, targetID: String, text: String) {
        let model = SelectManagementModel(apiClient: SelectAPIClientMock(.existingUser),
                                          content: .init(cities: [SelectAdminCity(id: "moscow", name: "Москва", groupCount: 1, visible: true)],
                                                         nicks: ["@olga:select.test": "olga_sokol"]))
        let entry = SelectAuditEntry(id: "1", at: .now, actorID: "@maxim:select.test", action: action, targetID: targetID.isEmpty ? nil : targetID,
                                     details: ["role": .string("admin")])
        
        #expect(model.text(of: entry) == text)
    }
    
    @Test("Every action the server writes has a title", arguments: [
        "user.block", "user.unblock", "user.role", "user.delete", "group.create", "group.admin", "group.remove", "complaint.view", "complaint.status",
        "complaint.attachment.view", "city.create", "city.update", "settings.update", "room.shutdown"
    ])
    func auditTitles(action: String) {
        #expect(SelectAuditEntry(id: "1", at: .now, actorID: "@maxim:select.test", action: action).title != action)
    }
    
    @Test("Recent dates are relative, older ones have the day")
    func dates() {
        #expect(Date.now.selectManagementFormatted.hasPrefix("Сегодня, "))
        #expect(Date.now.addingTimeInterval(-24 * 3600).selectManagementFormatted.hasPrefix("Вчера, "))
        #expect(Date(timeIntervalSince1970: 1_700_000_000).selectManagementFormatted.contains("нояб"))
    }
    
    @Test("Cities: a new one, hidden, and the limits saved")
    func platformSettings() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.adminCreateCityIdNameVisibleClosure = { id, name, visible in .success(SelectAdminCity(id: id, name: name, groupCount: 0, visible: visible)) }
        apiClient.adminUpdateCityIdNameVisibleClosure = { id, _, visible in .success(SelectAdminCity(id: id, name: "Москва", groupCount: 12, visible: visible ?? true)) }
        let model = SelectManagementModel(apiClient: apiClient)
        await model.loadSettings()
        #expect(model.settings.otpResendSeconds == 60)
        
        await model.addCity(name: "  ")
        #expect(apiClient.adminCreateCityIdNameVisibleCallsCount == 0)
        await model.addCity(name: "Тбилиси")
        #expect(model.cities.map(\.id) == ["moscow", "tbilisi"], "An existing city shows once")
        await model.addCity(name: "Казань")
        #expect(model.cities.last?.id == "kazan")
        await model.addCity(name: "Нижний Новгород", code: "NN", visible: false)
        #expect(model.cities.last == SelectAdminCity(id: "nn", name: "Нижний Новгород", groupCount: 0, visible: false))
        await model.addCity(name: "Сочи", code: "  ")
        #expect(model.cities.last?.id == "soci", "A blank code is no code")
        await model.updateCity(model.cities[0], name: " Москва и область ", visible: true)
        #expect(apiClient.adminUpdateCityIdNameVisibleReceivedArguments?.name == "Москва и область")
        await model.setVisible(false, of: model.cities[0])
        #expect(model.cities[0].visible == false)
        model.settings.otpResendSeconds = 90
        await model.saveSettings()
        #expect(apiClient.adminUpdateSettingsReceivedSettings?.otpResendSeconds == 90)
    }
    
    @Test("Every role and section has a title and a badge")
    func titles() {
        #expect(SelectPlatformRole.allCases.allSatisfy { !$0.title.isEmpty })
        #expect(SelectPlatformRole.superuser.badge == .admin)
        #expect(SelectManagementSection.allCases.allSatisfy { !$0.title.isEmpty })
        #expect(Set(SelectManagementSection.allCases.map(\.icon)).count == SelectManagementSection.allCases.count)
    }
}

private extension SelectComplaint {
    var resolved: SelectComplaint {
        SelectComplaint(complaintID: complaintID, status: .resolved, authorID: authorID, targetUserID: targetUserID, reason: reason, createdAt: createdAt,
                        roomID: roomID, eventID: eventID, comment: comment, resolution: "blocked", messages: messages, attachments: attachments)
    }
}
