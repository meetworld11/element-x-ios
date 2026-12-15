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

private extension SelectComplaint {
    var resolved: SelectComplaint {
        SelectComplaint(complaintID: complaintID, status: .resolved, authorID: authorID, targetUserID: targetUserID, reason: reason, createdAt: createdAt,
                        roomID: roomID, eventID: eventID, comment: comment, resolution: "blocked", messages: messages, attachments: attachments)
    }
}
