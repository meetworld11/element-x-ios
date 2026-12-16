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
    /// What the screens show, all empty until it loads.
    struct Content {
        var users: [SelectAdminUser] = []
        var complaints: [SelectComplaintSummary] = []
        /// The complaints' messages, by complaint ID.
        var complaintDetails: [String: SelectComplaint] = [:]
        var auditEntries: [SelectAuditEntry] = []
        var cities: [SelectAdminCity] = []
        var settings = SelectPlatformSettings()
        /// The nicks of the people in complaints and the audit log, by user ID.
        var nicks: [String: String] = [:]
    }
    
    private(set) var users: [SelectAdminUser]
    private(set) var complaints: [SelectComplaintSummary]
    private(set) var complaintDetails: [String: SelectComplaint]
    private(set) var auditEntries: [SelectAuditEntry]
    private(set) var cities: [SelectAdminCity]
    var settings: SelectPlatformSettings
    private(set) var hasFailed = false
    private var nicks: [String: String]
    /// The people asked for already: rows load at the same time.
    @ObservationIgnored private var requestedNicks: Set<String> = []
    
    var userQuery = ""
    var roleFilter: SelectPlatformRole?
    
    @ObservationIgnored let apiClient: SelectAPIClientProtocol
    
    /// `content` is what shows before loading, for previews.
    init(apiClient: SelectAPIClientProtocol, content: Content = .init()) {
        self.apiClient = apiClient
        users = content.users
        complaints = content.complaints
        complaintDetails = content.complaintDetails
        auditEntries = content.auditEntries
        cities = content.cities
        settings = content.settings
        nicks = content.nicks
    }
    
    var newComplaintCount: Int {
        complaints.count { $0.status != .resolved }
    }
    
    // MARK: Names
    
    /// «@olga_sokol», or the user ID until `loadNicks` knows the nick.
    func name(of userID: String) -> String {
        nicks[userID].map { "@\($0)" } ?? userID
    }
    
    func cityName(_ id: String?) -> String? {
        cities.first { $0.id == id }?.name
    }
    
    /// What an audit entry says: «Роль «Админ» выдана: @olga_sokol». A target without a name, e.g. a room, is left out.
    func text(of entry: SelectAuditEntry) -> String {
        let target: String? = if let targetID = entry.targetID {
            targetID.hasPrefix("@") ? name(of: targetID) : entry.action.hasPrefix("city.") ? cityName(targetID) ?? targetID : nil
        } else {
            nil
        }
        return [entry.title, target].compactMap(\.self).joined(separator: ": ")
    }
    
    // MARK: Loading
    
    func loadDashboard() async {
        async let complaints: Void = loadComplaints()
        async let audit: Void = loadAuditLog()
        async let cities: Void = loadCities()
        _ = await (complaints, audit, cities)
    }
    
    func loadCities() async {
        await handle(apiClient.adminCities()) { self.cities = $0 }
    }
    
    func loadUsers() async {
        let query = userQuery.trimmingCharacters(in: .whitespaces)
        await handle(apiClient.adminUsers(query: query.isEmpty ? nil : query, role: roleFilter, status: nil, cursor: nil, limit: 50)) { self.users = $0.users }
        for user in users {
            nicks[user.userID] = user.nick
        }
    }
    
    func loadComplaints() async {
        await handle(apiClient.adminComplaints(status: nil, cursor: nil, limit: 50)) { self.complaints = $0.complaints }
    }
    
    func loadAuditLog() async {
        await handle(apiClient.adminAuditLog(actorID: nil, cursor: nil, limit: 50)) { self.auditEntries = $0.entries }
    }
    
    func loadSettings() async {
        await loadCities()
        await handle(apiClient.adminSettings()) { self.settings = $0 }
    }
    
    /// Loads the messages attached to a complaint, once.
    func loadDetails(of complaintID: String) async {
        guard complaintDetails[complaintID] == nil else { return }
        await handle(apiClient.adminComplaint(id: complaintID)) { self.complaintDetails[complaintID] = $0 }
    }
    
    /// Complaints and audit entries carry user IDs: each row asks for its people's nicks once it shows. A deleted
    /// account keeps its ID.
    func loadNicks(_ userIDs: [String]) async {
        for userID in userIDs where userID.hasPrefix("@") && nicks[userID] == nil && requestedNicks.insert(userID).inserted {
            switch await apiClient.adminUser(id: userID) {
            case .success(let user):
                nicks[userID] = user.nick
            case .failure(.network):
                requestedNicks.remove(userID)
            case .failure:
                break
            }
        }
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
    
    /// A city with the given code, or a Latin one made from its name.
    func addCity(name: String, code: String = "", visible: Bool = true) async {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        let code = Self.cityID(for: code)
        let id = code.isEmpty ? Self.cityID(for: name) : code
        await handle(apiClient.adminCreateCity(id: id, name: name, visible: visible)) { city in
            // The backend answers an existing ID with that city: show it once.
            if let index = self.cities.firstIndex(where: { $0.id == city.id }) {
                self.cities[index] = city
            } else {
                self.cities.append(city)
            }
        }
    }
    
    func setVisible(_ visible: Bool, of city: SelectAdminCity) async {
        await updateCity(city, name: nil, visible: visible)
    }
    
    /// Renames a city, shows it in the catalogue or hides it; `nil` leaves the name.
    func updateCity(_ city: SelectAdminCity, name: String?, visible: Bool) async {
        await handle(apiClient.adminUpdateCity(id: city.id, name: name?.trimmingCharacters(in: .whitespacesAndNewlines), visible: visible)) { updated in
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

extension SelectAuditEntry {
    /// What happened, in words; an action this version doesn't know shows as the backend's code.
    var title: String {
        switch action {
        case "user.block": SL10n.screenSelectAuditUserBlock
        case "user.unblock": SL10n.screenSelectAuditUserUnblock
        case "user.role": roleTitle ?? SL10n.screenSelectAuditUserRole
        case "user.delete": SL10n.screenSelectAuditUserDelete
        case "group.create": SL10n.screenSelectAuditGroupCreate
        case "group.admin": SL10n.screenSelectAuditGroupAdmin
        case "group.remove": SL10n.screenSelectAuditGroupRemove
        case "complaint.view": SL10n.screenSelectAuditComplaintView
        case "complaint.status": SL10n.screenSelectAuditComplaintStatus
        case "complaint.attachment.view": SL10n.screenSelectAuditComplaintAttachment
        case "city.create": SL10n.screenSelectAuditCityCreate
        case "city.update": SL10n.screenSelectAuditCityUpdate
        case "settings.update": SL10n.screenSelectAuditSettingsUpdate
        case "room.shutdown": SL10n.screenSelectAuditRoomShutdown
        default: action
        }
    }
    
    private var roleTitle: String? {
        guard case .string(let value) = details?["role"], let role = SelectPlatformRole(rawValue: value) else { return nil }
        return SL10n.screenSelectAuditUserRoleTo(role.title)
    }
}

extension Date {
    /// «Сегодня, 12:41», «Вчера, 21:37», then «14 дек., 13:00»: the backend keeps the log for a year.
    var selectManagementFormatted: String {
        let time = formatted(date: .omitted, time: .shortened)
        if Calendar.current.isDateInToday(self) {
            return "\(SL10n.commonSelectToday), \(time)"
        } else if Calendar.current.isDateInYesterday(self) {
            return "\(SL10n.commonSelectYesterday), \(time)"
        } else {
            return formatted(.dateTime.day().month(.abbreviated).hour().minute())
        }
    }
}
