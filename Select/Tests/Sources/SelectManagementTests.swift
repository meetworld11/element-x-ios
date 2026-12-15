//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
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
        #expect(await model.complaint("9a8b7c6d-5e4f-4a3b-8c2d-1e0f9a8b7c6d")?.messages.count == 1)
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
    }
}

private extension SelectComplaint {
    var resolved: SelectComplaint {
        SelectComplaint(complaintID: complaintID, status: .resolved, authorID: authorID, targetUserID: targetUserID, reason: reason, createdAt: createdAt,
                        roomID: roomID, eventID: eventID, comment: comment, resolution: "blocked", messages: messages, attachments: attachments)
    }
}
