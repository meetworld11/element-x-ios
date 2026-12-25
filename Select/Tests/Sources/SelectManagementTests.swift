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
    
    @Test("Blocking from a complaint blocks the target with the confirmed reason, then resolves the complaint")
    func resolveByBlocking() async throws {
        let apiClient = SelectAPIClientMock(.existingUser)
        let model = SelectManagementModel(apiClient: apiClient)
        await model.loadComplaints()
        let complaint = try #require(model.complaints.first)
        #expect(model.openComplaintCount == 1)
        apiClient.adminUpdateComplaintIdStatusResolutionReturnValue = .success(SelectContract.response(SelectComplaint.self, of: .adminUpdateComplaint).resolved)
        
        await model.resolve(complaint, resolution: "blocked", blockReason: "Спам в группах")
        
        #expect(apiClient.adminBlockUserIdReasonReceivedArguments?.id == complaint.targetUserID)
        #expect(apiClient.adminBlockUserIdReasonReceivedArguments?.reason == "Спам в группах")
        #expect(apiClient.adminUpdateComplaintIdStatusResolutionReceivedArguments?.status == .resolved)
        #expect(model.openComplaintCount == 0)
    }
    
    @Test("Declining a complaint resolves it without blocking anyone")
    func resolveByDeclining() async throws {
        let apiClient = SelectAPIClientMock(.existingUser)
        let model = SelectManagementModel(apiClient: apiClient)
        await model.loadComplaints()
        let complaint = try #require(model.complaints.first)
        apiClient.adminUpdateComplaintIdStatusResolutionReturnValue = .success(SelectContract.response(SelectComplaint.self, of: .adminUpdateComplaint).resolved)
        #expect(model.openComplaintCount == 1)
        
        await model.resolve(complaint, resolution: "dismissed")
        
        #expect(apiClient.adminBlockUserIdReasonCallsCount == 0)
        #expect(apiClient.adminUpdateComplaintIdStatusResolutionReceivedArguments?.resolution == "dismissed")
        #expect(model.openComplaintCount == 0)
    }
    
    @Test("A complaint's reason shows in words, an unknown one as its code", arguments: [("spam", "Спам"), ("something_new", "something_new")])
    func complaintReason(reason: String, title: String) {
        let complaint = SelectComplaintSummary(complaintID: "1", status: .new, authorID: "@denis:select.test", targetUserID: "@olga:select.test", reason: reason, createdAt: .now)
        
        #expect(complaint.reasonTitle == title)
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
        
        #expect(await model.block(user, reason: "Спам"))
        #expect(apiClient.adminBlockUserIdReasonReceivedArguments?.reason == "Спам")
        #expect(model.users.first?.status == .blocked)
        #expect(await model.unblock(user))
        #expect(apiClient.adminUnblockUserIdCallsCount == 1)
        #expect(model.actionFailure == nil)
        
        apiClient.adminUnblockUserIdReturnValue = .failure(.network)
        #expect(await !model.unblock(user))
        #expect(model.actionFailure == SL10n.screenSelectGroupManagementFailed)
        #expect(!model.isWorking)
        
        model.dismissActionFailure()
        #expect(model.actionFailure == nil)
    }
    
    @Test("Every refused action says so and changes nothing")
    func refusedActions() async throws {
        let apiClient = SelectAPIClientMock(.existingUser)
        let model = SelectManagementModel(apiClient: apiClient)
        await model.loadUsers()
        await model.loadSettings()
        let user = try #require(model.users.first)
        let cities = model.cities
        let city = try #require(cities.first)
        apiClient.adminSetUserRoleUserIDRoleReturnValue = .failure(.network)
        apiClient.adminBlockUserIdReasonReturnValue = .failure(.network)
        apiClient.adminUpdateCityIdNameVisibleReturnValue = .failure(.network)
        apiClient.adminUpdateSettingsReturnValue = .failure(.network)
        let actions: [() async -> Bool] = [{ await model.setRole(.admin, of: user) },
                                           { await model.block(user, reason: "Спам") },
                                           { await model.updateCity(city, name: "Москва и область", visible: true) },
                                           { await model.saveSettings() }]
        
        for action in actions {
            #expect(await !action())
            #expect(model.actionFailure != nil)
            model.dismissActionFailure()
        }
        #expect(model.users.first == user)
        #expect(model.cities == cities)
    }
    
    @Test("A list that didn't load isn't an empty one, until it loads")
    func failedLoad() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.adminUsersQueryRoleStatusCursorLimitReturnValue = .failure(.network)
        let model = SelectManagementModel(apiClient: apiClient)
        
        await model.loadUsers()
        #expect(model.failedItems == [.users])
        #expect(!model.loadedItems.contains(.users))
        #expect(model.actionFailure == nil, "The screen says so itself")
        
        apiClient.adminUsersQueryRoleStatusCursorLimitReturnValue = .success(SelectAdminUserPage(users: []))
        await model.loadUsers()
        #expect(model.failedItems.isEmpty)
        #expect(model.loadedItems.contains(.users))
    }
    
    @Test("A block reason is cut to 500 code points without splitting a character")
    func blockReason() {
        let reason = String(repeating: "а", count: 500)
        #expect(SelectManagementModel.limitedReason(reason) == reason)
        #expect(SelectManagementModel.limitedReason(reason + "б") == reason)
        #expect(SelectManagementModel.limitedReason(String(repeating: "а", count: 499) + "🇷🇺") == String(repeating: "а", count: 499))
    }
    
    @Test("The dashboard, the audit log and a complaint's details load")
    func dashboard() async {
        let model = SelectManagementModel(apiClient: SelectAPIClientMock(.existingUser))
        
        await model.loadDashboard()
        
        #expect(model.auditEntries.map(\.action) == ["user.block"])
        #expect(model.openComplaintCount == 1)
        #expect(model.groupCount == 12, "The groups of every city")
        #expect(model.cityName("moscow") == "Москва")
        #expect(model.cityName(nil) == nil)
    }
    
    @Test("The numbers are unknown, not zero, until they load")
    func dashboardFailure() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        let cities = apiClient.adminCitiesReturnValue
        apiClient.adminCitiesReturnValue = .failure(.network)
        apiClient.adminComplaintsStatusCursorLimitReturnValue = .failure(.network)
        let model = SelectManagementModel(apiClient: apiClient)
        
        await model.loadDashboard()
        #expect(model.groupCount == nil)
        #expect(model.openComplaintCount == nil)
        #expect(model.hasDashboardFailed)
        
        apiClient.adminCitiesReturnValue = cities
        apiClient.adminComplaintsStatusCursorLimitReturnValue = .success(SelectComplaintPage(complaints: []))
        await model.loadDashboard()
        #expect(model.groupCount == 12)
        #expect(model.openComplaintCount == 0)
        #expect(!model.hasDashboardFailed)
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
    
    @Test("A complaint from a group names it, and removing its target closes the complaint")
    func removeFromGroup() async throws {
        let apiClient = SelectAPIClientMock(.existingUser)
        let model = SelectManagementModel(apiClient: apiClient)
        await model.loadComplaints()
        let complaint = try #require(model.complaints.first)
        #expect(model.group(of: complaint) == nil)
        #expect(model.text(of: complaint) == "Жалоба от: \(complaint.authorID)")
        
        await model.loadDetails(of: complaint.complaintID)
        await model.loadGroups()
        
        let group = try #require(model.group(of: complaint))
        #expect(model.text(of: complaint) == "Жалоба от: \(complaint.authorID) · \(group.name)")
        apiClient.adminUpdateComplaintIdStatusResolutionReturnValue = .success(SelectContract.response(SelectComplaint.self, of: .adminUpdateComplaint).resolved)
        
        #expect(await model.removeFromGroup(complaint))
        
        #expect(apiClient.adminRemoveGroupMemberGroupIDUserIDReasonReceivedArguments?.groupID == group.groupID)
        #expect(apiClient.adminRemoveGroupMemberGroupIDUserIDReasonReceivedArguments?.userID == complaint.targetUserID)
        #expect(apiClient.adminRemoveGroupMemberGroupIDUserIDReasonReceivedArguments?.reason == "[rules]", "A code, not the moderator's language")
        #expect(apiClient.adminUpdateComplaintIdStatusResolutionReceivedArguments?.status == .resolved)
        #expect(model.openComplaintCount == 0)
        #expect(model.actionFailure == nil)
    }
    
    @Test("A refused removal leaves the complaint open and says so")
    func removeFromGroupFailure() async throws {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.adminRemoveGroupMemberGroupIDUserIDReasonReturnValue = .failure(.network)
        let model = SelectManagementModel(apiClient: apiClient)
        await model.loadComplaints()
        let complaint = try #require(model.complaints.first)
        await model.loadDetails(of: complaint.complaintID)
        await model.loadGroups()
        
        #expect(await !model.removeFromGroup(complaint))
        
        #expect(model.actionFailure != nil)
        #expect(model.openComplaintCount == 1)
        #expect(apiClient.adminUpdateComplaintIdStatusResolutionCallsCount == 0)
    }
    
    @Test("A complaint that didn't close after the removal closes the next time, when the person isn't in the group any more")
    func removeFromGroupAgain() async throws {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.adminUpdateComplaintIdStatusResolutionReturnValue = .failure(.network)
        let model = SelectManagementModel(apiClient: apiClient)
        await model.loadComplaints()
        let complaint = try #require(model.complaints.first)
        await model.loadDetails(of: complaint.complaintID)
        await model.loadGroups()
        #expect(await !model.removeFromGroup(complaint))
        #expect(model.openComplaintCount == 1)
        
        apiClient.adminRemoveGroupMemberGroupIDUserIDReasonReturnValue = .failure(.server(SelectAPIServerError(status: 404, code: .notFound)))
        apiClient.adminUpdateComplaintIdStatusResolutionReturnValue = .success(SelectContract.response(SelectComplaint.self, of: .adminUpdateComplaint).resolved)
        
        #expect(await model.removeFromGroup(complaint))
        #expect(model.openComplaintCount == 0)
    }
    
    @Test("A complaint whose messages or group didn't load says so until they load")
    func incompleteComplaint() async throws {
        let apiClient = SelectAPIClientMock(.existingUser)
        let details = apiClient.adminComplaintIdReturnValue
        let groups = apiClient.groupsCityIDQueryCursorLimitReturnValue
        apiClient.adminComplaintIdReturnValue = .failure(.network)
        apiClient.groupsCityIDQueryCursorLimitReturnValue = .failure(.network)
        let model = SelectManagementModel(apiClient: apiClient)
        await model.loadComplaints()
        let complaint = try #require(model.complaints.first)
        #expect(!model.isIncomplete(complaint), "Still loading")
        
        await model.loadDetails(of: complaint.complaintID)
        await model.loadGroups()
        #expect(model.isIncomplete(complaint))
        
        apiClient.adminComplaintIdReturnValue = details
        await model.reload(complaint)
        #expect(model.isIncomplete(complaint), "The group is still unknown")
        
        apiClient.groupsCityIDQueryCursorLimitReturnValue = groups
        await model.reload(complaint)
        #expect(!model.isIncomplete(complaint))
        #expect(model.group(of: complaint) != nil)
    }
    
    @Test("The group of a complaint is found on any page of the catalogue, each page asked for once")
    func groupPages() async throws {
        let apiClient = SelectAPIClientMock(.existingUser)
        let group = try #require(SelectContract.response(SelectGroupPage.self, of: .groups).groups.first)
        apiClient.groupsCityIDQueryCursorLimitClosure = { _, _, cursor, _ in
            .success(cursor == nil ? SelectGroupPage(groups: [], nextCursor: "2") : SelectGroupPage(groups: [group]))
        }
        let model = SelectManagementModel(apiClient: apiClient)
        await model.loadComplaints()
        let complaint = try #require(model.complaints.first)
        await model.loadDetails(of: complaint.complaintID)
        
        await model.loadGroups()
        
        #expect(model.group(of: complaint)?.groupID == group.groupID)
        #expect(apiClient.groupsCityIDQueryCursorLimitCallsCount == 2)
    }
    
    @Test("People show by their Matrix name, by nick without one, by user ID when neither loads")
    func names() async {
        let clientProxy = ClientProxyMock(.init(userID: "@alice:select.test"))
        clientProxy.profileForClosure = { $0 == "@olga:select.test" ? .success(UserProfile(userID: $0, displayName: "Ольга Соколова")) : .failure(.forbiddenAccess) }
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.adminUserIdClosure = { id in
            id == "@gone:select.test" ? .failure(.network) : .success(SelectAdminUser(userID: id, nick: "denis_orlov", role: .model, status: .active, createdAt: .now))
        }
        let model = SelectManagementModel(apiClient: apiClient, userProfiles: SelectUserProfiles(clientProxy: clientProxy))
        #expect(model.name(of: "@olga:select.test") == "@olga:select.test")
        
        await model.loadNames(["@olga:select.test", "@denis:select.test", "@gone:select.test", "room"])
        
        #expect(model.name(of: "@olga:select.test") == "Ольга Соколова")
        #expect(model.name(of: "@denis:select.test") == "@denis_orlov")
        #expect(model.name(of: "@gone:select.test") == "@gone:select.test")
        #expect(Set(clientProxy.profileForReceivedInvocations) == ["@olga:select.test", "@denis:select.test", "@gone:select.test"], "Only people")
        #expect(apiClient.adminUserIdCallsCount == 2, "The nick is for people without a name")
        
        await model.loadNames(["@denis:select.test", "@gone:select.test"])
        #expect(apiClient.adminUserIdCallsCount == 3, "Again only after a network failure")
    }
    
    @Test("The list shows nicks until the names of its people load")
    func userNames() async throws {
        let clientProxy = ClientProxyMock(.init(userID: "@alice:select.test"))
        clientProxy.profileForReturnValue = .failure(.forbiddenAccess)
        let model = SelectManagementModel(apiClient: SelectAPIClientMock(.existingUser), userProfiles: SelectUserProfiles(clientProxy: clientProxy))
        
        await model.loadUsers()
        let user = try #require(model.users.first)
        #expect(model.name(of: user.userID) == "@anna_k")
        
        clientProxy.profileForReturnValue = .success(UserProfile(userID: user.userID, displayName: "Анна Смирнова"))
        await model.loadUsers()
        #expect(model.name(of: user.userID) == "Анна Смирнова")
    }
    
    @Test("An audit entry says what happened to whom", arguments: [
        ("user.role", "@olga:select.test", "Роль «Админ» выдана: Ольга Соколова"),
        ("user.block", "@denis:select.test", "Пользователь заблокирован: @denis_orlov"),
        ("user.unblock", "@gone:select.test", "Пользователь разблокирован: @gone:select.test"),
        ("city.create", "moscow", "Город добавлен: Москва"),
        ("city.update", "kazan", "Город изменён: kazan"),
        ("group.create", "!room:select.test", "Группа создана"),
        ("user.superuser.grant", "@olga:select.test", "Выдана роль суперюзера: Ольга Соколова"),
        ("user.superuser.revoke", "@denis:select.test", "Снята роль суперюзера: @denis_orlov"),
        ("user.delete", "@gone:select.test", "Аккаунт удалён"),
        ("user.delete", "@denis:select.test", "Аккаунт удалён: @denis_orlov"),
        ("something.new", "", "something.new")
    ])
    func auditText(action: String, targetID: String, text: String) {
        let model = SelectManagementModel(apiClient: SelectAPIClientMock(.existingUser),
                                          userProfiles: SelectUserProfiles(profiles: [UserProfile(userID: "@olga:select.test", displayName: "Ольга Соколова")]),
                                          content: .init(cities: [SelectAdminCity(id: "moscow", name: "Москва", groupCount: 1, visible: true)],
                                                         nicks: ["@denis:select.test": "denis_orlov"]))
        let entry = SelectAuditEntry(id: "1", at: .now, actorID: "@maxim:select.test", action: action, targetID: targetID.isEmpty ? nil : targetID,
                                     details: ["role": .string("admin")])
        
        #expect([entry.title, model.target(of: entry)].compactMap(\.self).joined(separator: ": ") == text)
    }
    
    @Test("The audit log is split by day, each entry with the person it's about or, without one, who did it")
    func auditDays() throws {
        let now = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 5, day: 14, hour: 15)))
        let entries = [SelectAuditEntry(id: "1", at: now.addingTimeInterval(-3600), actorID: "@maxim:select.test", action: "user.block", targetID: "@denis:select.test"),
                       SelectAuditEntry(id: "2", at: now.addingTimeInterval(-7200), actorID: "@maxim:select.test", action: "city.update", targetID: "moscow"),
                       SelectAuditEntry(id: "3", at: now.addingTimeInterval(-24 * 3600), actorID: "@maxim:select.test", action: "user.delete", targetID: "@gone:select.test")]
        let model = SelectManagementModel(apiClient: SelectAPIClientMock(.existingUser), content: .init(auditEntries: entries)) { now }
        
        #expect(model.auditDays.map(\.title) == ["Сегодня", "Вчера"])
        #expect(model.auditDays.map { $0.entries.map(\.id) } == [["1", "2"], ["3"]])
        #expect(entries.map(model.personID) == ["@denis:select.test", "@maxim:select.test", "@maxim:select.test"])
    }
    
    @Test("Every action the server writes has a title", arguments: [
        "user.block", "user.unblock", "user.role", "user.delete", "user.superuser.grant", "user.superuser.revoke", "group.create", "group.admin", "group.remove", "complaint.view", "complaint.status",
        "complaint.attachment.view", "city.create", "city.update", "settings.update", "room.shutdown"
    ])
    func auditTitles(action: String) {
        #expect(SelectAuditEntry(id: "1", at: .now, actorID: "@maxim:select.test", action: action).title != action)
    }
    
    @Test("Recent dates are relative, older ones have the day")
    func dates() throws {
        let now = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 5, day: 14, hour: 15)))
        let today = SelectManagementDate(now.addingTimeInterval(-3600), now: now)
        let yesterday = SelectManagementDate(now.addingTimeInterval(-24 * 3600), now: now)
        let older = SelectManagementDate(now.addingTimeInterval(-48 * 3600), now: now)
        
        #expect(today.full == "Сегодня, 14:00")
        #expect(today.short == "14:00")
        #expect(today.inline == "сегодня, 14:00")
        #expect(yesterday.full == "Вчера, 15:00")
        #expect(yesterday.short == "Вчера, 15:00")
        #expect(older.day == "12 мая")
        #expect(older.full == "12 мая, 15:00")
        #expect(older.inline == "12 мая, 15:00")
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
        await model.addCity(name: "Казань")
        #expect(model.cities.last?.id == "kazan")
        await model.addCity(name: "Нижний Новгород", code: "NN", visible: false)
        #expect(model.cities.last == SelectAdminCity(id: "nn", name: "Нижний Новгород", groupCount: 0, visible: false))
        await model.addCity(name: "Сочи", code: "  ")
        #expect(model.cities.last?.id == "soci", "A blank code is no code")
        await model.updateCity(model.cities[0], name: " Москва и область ", visible: true)
        #expect(apiClient.adminUpdateCityIdNameVisibleReceivedArguments?.name == "Москва и область")
        await model.updateCity(model.cities[0], name: nil, visible: false)
        #expect(model.cities[0].visible == false)
        model.settings.otpResendSeconds = 90
        await model.saveSettings()
        #expect(apiClient.adminUpdateSettingsReceivedSettings?.otpResendSeconds == 90)
    }
    
    @Test("Loading again keeps the limits being edited and takes the others; once saved, the server's values show")
    func reloadWithEditedLimits() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.adminSettingsReturnValue = .success(SelectPlatformSettings(otpPerPhonePerHour: 5, otpResendSeconds: 60, otpMaxInvalidAttempts: 5))
        let model = SelectManagementModel(apiClient: apiClient)
        await model.loadSettings()
        #expect(model.settings.otpPerPhonePerHour == 5)
        model.settings.otpPerPhonePerHour = 775
        model.settings.otpMaxInvalidAttempts = nil
        
        apiClient.adminSettingsReturnValue = .success(SelectPlatformSettings(otpPerPhonePerHour: 6, otpResendSeconds: 90, otpMaxInvalidAttempts: 5))
        await model.loadSettings()
        #expect(model.settings == SelectPlatformSettings(otpPerPhonePerHour: 775, otpResendSeconds: 90))
        
        apiClient.adminUpdateSettingsClosure = { [model] settings in
            #expect(settings.otpPerPhonePerHour == 775)
            // Typed before the answer.
            model.settings.otpResendSeconds = 120
            return .success(SelectPlatformSettings(otpPerPhonePerHour: 775, otpResendSeconds: 90, otpMaxInvalidAttempts: 5))
        }
        #expect(await model.saveSettings())
        #expect(model.settings == SelectPlatformSettings(otpPerPhonePerHour: 775, otpResendSeconds: 120, otpMaxInvalidAttempts: 5))
        
        apiClient.adminSettingsReturnValue = .success(SelectPlatformSettings(otpPerPhonePerHour: 8, otpResendSeconds: 90, otpMaxInvalidAttempts: 5))
        await model.loadSettings()
        #expect(model.settings.otpPerPhonePerHour == 8, "Saved, so no longer edited")
    }
    
    @Test("A city with a taken code isn't added, and the code is named")
    func takenCity() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.adminCreateCityIdNameVisibleReturnValue = .failure(.server(SelectAPIServerError(status: 409, code: .conflict, field: "id")))
        let model = SelectManagementModel(apiClient: apiClient)
        await model.loadCities()
        let cities = model.cities
        
        #expect(await !model.addCity(name: "Тбилиси"))
        
        #expect(model.cities == cities)
        #expect(model.actionFailure == SL10n.screenSelectManagementCityTaken("tbilisi"))
    }
    
    @Test("Phones and nicks are searched as the backend stores them, anything else as typed",
          arguments: [(" +7 916 555-01-27 ", "+79165550127"), ("+7 (916) 555\u{2011}01\u{2011}27", "+79165550127"), ("8 916 555-01-27", "+79165550127"), ("79165550127", "+79165550127"),
                      ("+٧٩١٦٥٥٥٠١٢٧", "+79165550127"), ("٨٩١٦٥٥٥٠١٢٧", "+79165550127"),
                      ("89165550", "89165550"), ("olga_sokol", "olga_sokol"), ("@olga_sokol", "olga_sokol"), ("@", ""), ("ужин 21", "ужин 21"), ("", "")])
    func searchQuery(text: String, query: String) {
        #expect(SelectManagementModel.searchQuery(from: text) == query)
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
