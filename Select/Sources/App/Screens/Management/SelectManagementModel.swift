//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Observation

/// The superuser's «Управление» (Figma «Главная управления», «Пользователи и роли», «Жалобы», «Настройки
/// платформы»): users and their roles, complaints, the audit log, cities and platform limits.
@MainActor @Observable
final class SelectManagementModel {
    private(set) var users: [SelectAdminUser] = []
    private(set) var complaints: [SelectComplaintSummary] = []
    private(set) var auditEntries: [SelectAuditEntry] = []
    private(set) var cities: [SelectAdminCity] = []
    var settings = SelectPlatformSettings()
    private(set) var hasFailed = false
    
    var userQuery = ""
    var roleFilter: SelectPlatformRole?
    
    @ObservationIgnored let apiClient: SelectAPIClientProtocol
    
    init(apiClient: SelectAPIClientProtocol) {
        self.apiClient = apiClient
    }
    
    var newComplaintCount: Int {
        complaints.count { $0.status != .resolved }
    }
    
    // MARK: Loading
    
    func loadDashboard() async {
        async let complaints: Void = loadComplaints()
        async let audit: Void = loadAuditLog()
        _ = await (complaints, audit)
    }
    
    func loadUsers() async {
        let query = userQuery.trimmingCharacters(in: .whitespaces)
        await handle(apiClient.adminUsers(query: query.isEmpty ? nil : query, role: roleFilter, status: nil, cursor: nil, limit: 50)) { self.users = $0.users }
    }
    
    func loadComplaints() async {
        await handle(apiClient.adminComplaints(status: nil, cursor: nil, limit: 50)) { self.complaints = $0.complaints }
    }
    
    func loadAuditLog() async {
        await handle(apiClient.adminAuditLog(actorID: nil, cursor: nil, limit: 50)) { self.auditEntries = $0.entries }
    }
    
    func loadSettings() async {
        await handle(apiClient.adminCities()) { self.cities = $0 }
        await handle(apiClient.adminSettings()) { self.settings = $0 }
    }
    
    func complaint(_ id: String) async -> SelectComplaint? {
        var complaint: SelectComplaint?
        await handle(apiClient.adminComplaint(id: id)) { complaint = $0 }
        return complaint
    }
    
    // MARK: Actions
    
    func setRole(_ role: SelectSelfAssignedRole, of user: SelectAdminUser) async {
        await handle(apiClient.adminSetUserRole(userID: user.userID, role: role), then: replace)
    }
    
    func block(_ user: SelectAdminUser, reason: String) async {
        await handle(apiClient.adminBlockUser(id: user.userID, reason: reason), then: replace)
    }
    
    func unblock(_ user: SelectAdminUser) async {
        await handle(apiClient.adminUnblockUser(id: user.userID), then: replace)
    }
    
    /// Closes a complaint, blocking its target first when `blocksTarget`.
    func resolve(_ complaint: SelectComplaintSummary, resolution: String, blocksTarget: Bool) async {
        if blocksTarget {
            guard case .success = await apiClient.adminBlockUser(id: complaint.targetUserID, reason: complaint.reason) else {
                hasFailed = true
                return
            }
        }
        await handle(apiClient.adminUpdateComplaint(id: complaint.complaintID, status: .resolved, resolution: resolution)) { updated in
            self.complaints = self.complaints.map { summary in
                summary.complaintID == updated.complaintID
                    ? SelectComplaintSummary(complaintID: summary.complaintID, status: updated.status, authorID: summary.authorID,
                                             targetUserID: summary.targetUserID, reason: summary.reason, createdAt: summary.createdAt)
                    : summary
            }
        }
    }
    
    /// A city with a Latin ID made from its name.
    func addCity(name: String) async {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        await handle(apiClient.adminCreateCity(id: Self.cityID(for: name), name: name, visible: true)) { city in
            // The backend answers an existing ID with that city: show it once.
            if let index = self.cities.firstIndex(where: { $0.id == city.id }) {
                self.cities[index] = city
            } else {
                self.cities.append(city)
            }
        }
    }
    
    func setVisible(_ visible: Bool, of city: SelectAdminCity) async {
        await handle(apiClient.adminUpdateCity(id: city.id, name: nil, visible: visible)) { updated in
            self.cities = self.cities.map { $0.id == updated.id ? updated : $0 }
        }
    }
    
    func saveSettings() async {
        await handle(apiClient.adminUpdateSettings(settings)) { self.settings = $0 }
    }
    
    /// «Санкт-Петербург» → `sankt-peterburg`.
    static func cityID(for name: String) -> String {
        let latin = name.applyingTransform(.toLatin, reverse: false)?.applyingTransform(.stripDiacritics, reverse: false) ?? name
        return latin.lowercased()
            // ASCII only: transliteration leaves marks like the soft sign's «ʹ».
            .map { $0.isASCII && ($0.isLetter || $0.isNumber) ? String($0) : "-" }
            .joined()
            .split(separator: "-")
            .joined(separator: "-")
    }
    
    private func replace(_ user: SelectAdminUser) {
        users = users.map { $0.userID == user.userID ? user : $0 }
    }
    
    private func handle<Value>(_ result: Result<Value, SelectAPIError>, then onSuccess: (Value) -> Void) {
        switch result {
        case .success(let value):
            hasFailed = false
            onSuccess(value)
        case .failure(let error):
            MXLog.error("Management request failed: \(error)")
            hasFailed = true
        }
    }
}
