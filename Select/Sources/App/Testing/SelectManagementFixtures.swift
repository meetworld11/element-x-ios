//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// The data of the «Управление» Figma frames, for previews.
@MainActor
enum SelectManagementFixtures {
    static let cities = [SelectAdminCity(id: "moscow", name: "Москва", groupCount: 12, visible: true),
                         SelectAdminCity(id: "spb", name: "Санкт-Петербург", groupCount: 7, visible: true),
                         SelectAdminCity(id: "london", name: "Лондон", groupCount: 5, visible: false)]
    
    static let users = [user("olga", nick: "olga_sokol", phone: "+79165550127", cityID: "moscow", role: .admin),
                        user("anna", nick: "anna_smirnova", phone: "+79165550418", cityID: "spb", role: .model),
                        user("denis", nick: "denis_orlov", phone: "+79165550933", cityID: "moscow", role: .manager, status: .blocked, blockedReason: "Спам в группах")]
    
    /// Long ago: a recent date would read «Вчера» in the snapshots and change the next day.
    private static let date = Calendar.current.date(from: DateComponents(year: 2026, month: 6, day: 1, hour: 10, minute: 46)) ?? .distantPast
    
    private static let complaints = [SelectComplaintSummary(complaintID: "minor", status: .new, authorID: "@marina:select.test", targetUserID: "@vitaly:select.test",
                                                            reason: "minor", createdAt: date),
                                     SelectComplaintSummary(complaintID: "spam", status: .new, authorID: "@denis:select.test", targetUserID: "@kristina:select.test",
                                                            reason: "spam", createdAt: date.addingTimeInterval(-54000))]
    
    private static let messages = ["minor": ["Привет! Ужин сегодня в 21:00, есть два места", "Мне 15, но меня пустят, если скажешь, что мне 18"],
                                   "spam": ["Переводите деньги на карту, сверху будет бонус 30%"]]
    
    /// A model that shows its content at once and gets the same from the backend.
    static func model() -> SelectManagementModel {
        let details = complaints.map { complaint in
            let messages = (messages[complaint.complaintID] ?? []).enumerated().map { index, body in
                SelectComplaintMessage(eventID: "$\(complaint.complaintID)\(index)", senderID: complaint.targetUserID, sentAt: date, body: body)
            }
            return SelectComplaint(complaintID: complaint.complaintID, status: complaint.status, authorID: complaint.authorID, targetUserID: complaint.targetUserID,
                                   reason: complaint.reason, createdAt: complaint.createdAt, messages: messages, attachments: [])
        }
        let auditEntries = [SelectAuditEntry(id: "1", at: date, actorID: "@maxim:select.test", action: "user.role", targetID: "@olga:select.test", details: ["role": .string("admin")]),
                            SelectAuditEntry(id: "2", at: date, actorID: "@maxim:select.test", action: "user.block", targetID: "@denis:select.test"),
                            SelectAuditEntry(id: "3", at: date, actorID: "@maxim:select.test", action: "city.update", targetID: "london")]
        let settings = SelectPlatformSettings(otpPerPhonePerHour: 5, otpResendSeconds: 60, otpMaxInvalidAttempts: 5, contactsMatchDailyLimit: 1000)
        // Denis has no Matrix profile: he shows by his nick.
        let names = ["marina": "Марина Белова", "vitaly": "Виталий Зуев", "kristina": "Кристина Лаврова", "olga": "Ольга Соколова", "anna": "Анна Смирнова", "maxim": "Максим Громов"]
        let profiles = names.map { UserProfile(userID: "@\($0.key):select.test", displayName: $0.value) }
        
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.adminUsersQueryRoleStatusCursorLimitReturnValue = .success(SelectAdminUserPage(users: users))
        apiClient.adminComplaintsStatusCursorLimitReturnValue = .success(SelectComplaintPage(complaints: complaints))
        apiClient.adminAuditLogActorIDCursorLimitReturnValue = .success(SelectAuditLogPage(entries: auditEntries))
        apiClient.adminCitiesReturnValue = .success(cities)
        apiClient.adminSettingsReturnValue = .success(settings)
        apiClient.groupsCityIDQueryCursorLimitReturnValue = .success(SelectGroupPage(groups: []))
        return SelectManagementModel(apiClient: apiClient,
                                     userProfiles: SelectUserProfiles(profiles: profiles),
                                     content: .init(users: users,
                                                    complaints: complaints,
                                                    complaintDetails: Dictionary(uniqueKeysWithValues: details.map { ($0.complaintID, $0) }),
                                                    auditEntries: auditEntries,
                                                    cities: cities,
                                                    settings: settings))
    }
    
    /// Nobody found and no complaints.
    static func emptyModel() -> SelectManagementModel {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.adminUsersQueryRoleStatusCursorLimitReturnValue = .success(SelectAdminUserPage(users: []))
        apiClient.adminComplaintsStatusCursorLimitReturnValue = .success(SelectComplaintPage(complaints: []))
        return SelectManagementModel(apiClient: apiClient, content: .init(loadedItems: [.users, .complaints]))
    }
    
    /// Every request fails, or every one but the list of complaints: they're without their messages and groups then.
    static func failingModel(complaintsLoad: Bool = true) -> SelectManagementModel {
        let complaints = complaintsLoad ? complaints : []
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.adminCitiesReturnValue = .failure(.network)
        apiClient.adminAuditLogActorIDCursorLimitReturnValue = .failure(.network)
        apiClient.adminUsersQueryRoleStatusCursorLimitReturnValue = .failure(.network)
        apiClient.adminComplaintsStatusCursorLimitReturnValue = complaintsLoad ? .success(SelectComplaintPage(complaints: complaints)) : .failure(.network)
        apiClient.adminComplaintIdReturnValue = .failure(.network)
        apiClient.groupsCityIDQueryCursorLimitReturnValue = .failure(.network)
        let nicks = ["marina": "marina_bel", "vitaly": "vitaly_z", "denis": "denis_orlov", "kristina": "kris_lavrova"]
        return SelectManagementModel(apiClient: apiClient,
                                     content: .init(complaints: complaints,
                                                    nicks: Dictionary(uniqueKeysWithValues: nicks.map { ("@\($0.key):select.test", $0.value) }),
                                                    failedItems: Set([.users, .groups, .cities, .auditLog] + (complaintsLoad ? [] : [.complaints]) + complaints.map { .complaintDetails($0.complaintID) })))
    }
    
    private static func user(_ id: String, nick: String, phone: String, cityID: String, role: SelectPlatformRole,
                             status: SelectAdminUserStatus = .active, blockedReason: String? = nil) -> SelectAdminUser {
        SelectAdminUser(userID: "@\(id):select.test", nick: nick, phone: phone, cityID: cityID, role: role, status: status, blockedReason: blockedReason, createdAt: date)
    }
}
