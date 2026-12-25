//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Observation

/// The superuser's «Управление»: users and their roles, complaints, the audit log, cities and platform limits.
@Observable
final class SelectManagementModel {
    /// What loads by itself, each with its own failure.
    enum Item: Hashable {
        case users
        case complaints
        case complaintDetails(String)
        case groups
        case auditLog
        case cities
        case settings
    }
    
    /// What the screens show, all empty until it loads.
    struct Content {
        var users: [SelectAdminUser] = []
        var complaints: [SelectComplaintSummary] = []
        /// The complaints' messages, by complaint ID.
        var complaintDetails: [String: SelectComplaint] = [:]
        var auditEntries: [SelectAuditEntry] = []
        var cities: [SelectAdminCity] = []
        var settings = SelectPlatformSettings()
        /// The catalogue's groups, for the complaints about their members.
        var groups: [SelectGroupSummary] = []
        /// The nicks of the people in complaints and the audit log, by user ID.
        var nicks: [String: String] = [:]
        var loadedItems: Set<Item> = []
        var failedItems: Set<Item> = []
    }
    
    private(set) var users: [SelectAdminUser]
    private(set) var complaints: [SelectComplaintSummary]
    private(set) var complaintDetails: [String: SelectComplaint]
    private(set) var auditEntries: [SelectAuditEntry]
    private(set) var cities: [SelectAdminCity]
    /// What the fields show, with the changes that aren't saved yet.
    var settings: SelectPlatformSettings
    @ObservationIgnored private var savedSettings: SelectPlatformSettings
    /// An empty list says so only once it has loaded.
    private(set) var loadedItems: Set<Item>
    private(set) var failedItems: Set<Item>
    /// Why the last action failed, until the alert with it closes.
    private(set) var actionFailure: String?
    private var runningActionCount = 0
    /// The catalogue's groups by room ID: a complaint carries only the room.
    private var groups: [String: SelectGroupSummary]
    private var nicks: [String: String]
    /// The people whose nicks are asked for already: rows load at the same time.
    @ObservationIgnored private var requestedNicks: Set<String> = []
    
    var userQuery = ""
    var roleFilter: SelectPlatformRole?
    
    @ObservationIgnored let apiClient: SelectAPIClientProtocol
    @ObservationIgnored let userProfiles: SelectUserProfiles
    @ObservationIgnored let now: () -> Date
    
    /// `content` is what shows before loading, for previews.
    init(apiClient: SelectAPIClientProtocol,
         userProfiles: SelectUserProfiles = .init(),
         content: Content = .init(),
         now: @escaping () -> Date = { .now }) {
        self.apiClient = apiClient
        self.userProfiles = userProfiles
        self.now = now
        users = content.users
        complaints = content.complaints
        complaintDetails = content.complaintDetails
        auditEntries = content.auditEntries
        cities = content.cities
        settings = content.settings
        savedSettings = content.settings
        groups = Self.byRoomID(content.groups)
        nicks = content.nicks
        loadedItems = content.loadedItems
        failedItems = content.failedItems
        updateNicks(of: content.users)
    }
    
    /// `nil` until the complaints load: no complaints and not knowing aren't the same.
    var openComplaintCount: Int? {
        guard loadedItems.contains(.complaints) || !complaints.isEmpty else { return nil }
        return complaints.count { $0.status != .resolved }
    }
    
    var isWorking: Bool {
        runningActionCount > 0
    }
    
    /// Every group is in a city, and the cities carry their counts; `nil` until they load.
    var groupCount: Int? {
        guard loadedItems.contains(.cities) || !cities.isEmpty else { return nil }
        return cities.map(\.groupCount).reduce(0, +)
    }
    
    var hasDashboardFailed: Bool {
        !failedItems.isDisjoint(with: [.complaints, .cities, .auditLog])
    }
    
    // MARK: Names
    
    /// «Ольга Соколова» from the Matrix profile, «@olga_sokol» without one, the user ID until either is known.
    func name(of userID: String) -> String {
        userProfiles.name(of: userID) ?? nicks[userID].map { "@\($0)" } ?? userID
    }
    
    func cityName(_ id: String?) -> String? {
        cities.first { $0.id == id }?.name
    }
    
    /// Whom or what an audit entry is about; `nil` for a target without a name, e.g. a room.
    func target(of entry: SelectAuditEntry) -> String? {
        guard let targetID = entry.targetID else { return nil }
        if targetID.hasPrefix("@") {
            let name = name(of: targetID)
            // A deleted account has no profile left: its bare Matrix ID says nothing.
            return entry.action == "user.delete" && name == targetID ? nil : name
        }
        return entry.action.hasPrefix("city.") ? cityName(targetID) ?? targetID : nil
    }
    
    /// The person an audit entry is about, or who did it when it isn't about a person.
    func personID(of entry: SelectAuditEntry) -> String {
        guard let targetID = entry.targetID, targetID.hasPrefix("@"), target(of: entry) != nil else { return entry.actorID }
        return targetID
    }
    
    /// The group a complaint comes from; `nil` for a direct chat, a profile, and until the details and the groups load.
    func group(of complaint: SelectComplaintSummary) -> SelectGroupSummary? {
        complaintDetails[complaint.complaintID]?.roomID.flatMap { groups[$0] }
    }
    
    /// Who complains, and in which group: «Жалоба от: Марина Белова · Ужины в центре».
    func text(of complaint: SelectComplaintSummary) -> String {
        let author = name(of: complaint.authorID)
        guard let group = group(of: complaint) else {
            return SL10n.screenSelectManagementComplaintFrom(author)
        }
        return SL10n.screenSelectManagementComplaintFromGroup(author, group.name)
    }
    
    /// The audit log by day, in the backend's order: the latest first.
    var auditDays: [SelectAuditDay] {
        var days: [SelectAuditDay] = []
        for entry in auditEntries {
            let date = Calendar.current.startOfDay(for: entry.at)
            if days.last?.id == date {
                days[days.count - 1].entries.append(entry)
            } else {
                days.append(SelectAuditDay(id: date, title: SelectManagementDate(entry.at, now: now()).day, entries: [entry]))
            }
        }
        return days
    }
    
    // MARK: Loading
    
    func loadDashboard() async {
        async let complaints: Void = loadComplaints()
        async let audit: Void = loadAuditLog()
        async let cities: Void = loadCities()
        _ = await (complaints, audit, cities)
    }
    
    func loadCities() async {
        await finish(.cities, apiClient.adminCities()) { self.cities = $0 }
    }
    
    /// The backend finds a phone only by its exact E.164 form, and the list shows it with spaces. A nick is stored without
    /// the «@» it shows with.
    static func searchQuery(from text: String) -> String {
        let query = text.trimmingCharacters(in: .whitespaces)
        if query.hasPrefix("@") {
            return String(query.dropFirst())
        }
        let compact = query.filter { !" ()-\u{00A0}\u{2011}".contains($0) }
        let digits = compact.selectASCIIDigits
        if compact.hasPrefix("+"), digits.count == compact.count - 1 {
            return "+\(digits)"
        }
        // A Russian number the way people write it: «8 916 …» or «7 916 …».
        if compact.count == 11, digits.count == 11, digits.hasPrefix("8") || digits.hasPrefix("7") {
            return "+7\(digits.dropFirst())"
        }
        return query
    }
    
    func loadUsers() async {
        let query = Self.searchQuery(from: userQuery)
        let result = await apiClient.adminUsers(query: query.isEmpty ? nil : query, role: roleFilter, status: nil, cursor: nil, limit: 50)
        // The answer to the previous search.
        guard !Task.isCancelled else { return }
        finish(.users, result) { self.users = $0.users }
        updateNicks(of: users)
        await userProfiles.load(users.map(\.userID))
    }
    
    func loadComplaints() async {
        await finish(.complaints, apiClient.adminComplaints(status: nil, cursor: nil, limit: 50)) { self.complaints = $0.complaints }
    }
    
    func loadAuditLog() async {
        await finish(.auditLog, apiClient.adminAuditLog(actorID: nil, cursor: nil, limit: 50)) { self.auditEntries = $0.entries }
    }
    
    func loadSettings() async {
        await loadCities()
        await finish(.settings, apiClient.adminSettings()) { show($0) }
    }
    
    /// Loads the messages attached to a complaint, once.
    func loadDetails(of complaintID: String) async {
        guard complaintDetails[complaintID] == nil else { return }
        await finish(.complaintDetails(complaintID), apiClient.adminComplaint(id: complaintID)) { self.complaintDetails[complaintID] = $0 }
    }
    
    /// The whole catalogue: the backend has no way to ask for a group by its room.
    func loadGroups() async {
        var cursor: String?
        repeat {
            let result = await apiClient.groups(cityID: nil, query: nil, cursor: cursor, limit: 100)
            var nextCursor: String?
            finish(.groups, result) { page in
                groups.merge(Self.byRoomID(page.groups)) { _, new in new }
                nextCursor = page.nextCursor
            }
            // The same cursor again would never end.
            cursor = nextCursor == cursor ? nil : nextCursor
        } while cursor != nil
    }
    
    /// Whether a complaint shows without its messages, or without the group it may come from, because they didn't load.
    func isIncomplete(_ complaint: SelectComplaintSummary) -> Bool {
        guard let details = complaintDetails[complaint.complaintID] else {
            return failedItems.contains(.complaintDetails(complaint.complaintID))
        }
        return details.roomID != nil && group(of: complaint) == nil && failedItems.contains(.groups)
    }
    
    /// Loads what is missing in an incomplete complaint.
    func reload(_ complaint: SelectComplaintSummary) async {
        await loadDetails(of: complaint.complaintID)
        if failedItems.contains(.groups) {
            await loadGroups()
        }
    }
    
    /// Complaints and audit entries carry user IDs: each row asks for its people once it shows. The nick takes a request
    /// of its own, so only people without a name are asked for it. A deleted account keeps its ID.
    func loadNames(_ userIDs: [String]) async {
        let userIDs = userIDs.filter { $0.hasPrefix("@") }
        await userProfiles.load(userIDs)
        for userID in userIDs where userProfiles.name(of: userID) == nil && nicks[userID] == nil && requestedNicks.insert(userID).inserted {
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
    
    // Each tells whether it succeeded; `actionFailure` says why not.
    
    @discardableResult
    func setRole(_ role: SelectSelfAssignedRole, of user: SelectAdminUser) async -> Bool {
        await perform({ await self.apiClient.adminSetUserRole(userID: user.userID, role: role) }, then: replace)
    }
    
    @discardableResult
    func block(_ user: SelectAdminUser, reason: String) async -> Bool {
        await perform({ await self.apiClient.adminBlockUser(id: user.userID, reason: reason) }, then: replace)
    }
    
    @discardableResult
    func unblock(_ user: SelectAdminUser) async -> Bool {
        await perform({ await self.apiClient.adminUnblockUser(id: user.userID) }, then: replace)
    }
    
    /// Closes a complaint, blocking its target first when there's a `blockReason`.
    @discardableResult
    func resolve(_ complaint: SelectComplaintSummary, resolution: String, blockReason: String? = nil) async -> Bool {
        if let blockReason {
            guard await perform({ await self.apiClient.adminBlockUser(id: complaint.targetUserID, reason: blockReason) }, then: replace) else { return false }
        }
        return await perform {
            await self.apiClient.adminUpdateComplaint(id: complaint.complaintID, status: .resolved, resolution: resolution)
        } then: { updated in
            self.complaints = self.complaints.map { summary in
                summary.complaintID == updated.complaintID
                    ? SelectComplaintSummary(complaintID: summary.complaintID, status: updated.status, authorID: summary.authorID,
                                             targetUserID: summary.targetUserID, reason: summary.reason, createdAt: summary.createdAt)
                    : summary
            }
        }
    }
    
    /// Removes the complaint's target from its group, then closes the complaint.
    @discardableResult
    func removeFromGroup(_ complaint: SelectComplaintSummary) async -> Bool {
        guard let group = group(of: complaint) else { return false }
        let isRemoved = await perform {
            let result = await self.apiClient.adminRemoveGroupMember(groupID: group.groupID, userID: complaint.targetUserID,
                                                                     reason: SelectModerationReason.encode(.rules, comment: ""))
            // Not in the group any more: they left, or the complaint didn't close after removing them.
            if case .failure(.server(let error)) = result, error.code == .notFound {
                return .success(())
            }
            return result
        } then: { _ in }
        guard isRemoved else { return false }
        return await resolve(complaint, resolution: "removed")
    }
    
    /// A city with the given code, or a Latin one made from its name. The backend refuses a code that is taken.
    @discardableResult
    func addCity(name: String, code: String = "", visible: Bool = true) async -> Bool {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return false }
        let code = Self.cityID(for: code)
        let id = code.isEmpty ? Self.cityID(for: name) : code
        return await perform {
            await self.apiClient.adminCreateCity(id: id, name: name, visible: visible)
        } then: {
            self.cities.append($0)
        } failureMessage: { error in
            if case .server(let error) = error, error.code == .conflict {
                SL10n.screenSelectManagementCityTaken(id)
            } else {
                SL10n.screenSelectGroupManagementFailed
            }
        }
    }
    
    /// Renames a city, shows it in the catalogue or hides it; `nil` leaves the name.
    @discardableResult
    func updateCity(_ city: SelectAdminCity, name: String?, visible: Bool) async -> Bool {
        await perform {
            await self.apiClient.adminUpdateCity(id: city.id, name: name?.trimmingCharacters(in: .whitespacesAndNewlines), visible: visible)
        } then: { updated in
            self.cities = self.cities.map { $0.id == updated.id ? updated : $0 }
        }
    }
    
    @discardableResult
    func saveSettings() async -> Bool {
        let sentSettings = settings
        return await perform {
            await self.apiClient.adminUpdateSettings(sentSettings)
        } then: {
            self.savedSettings = sentSettings
            self.show($0)
        }
    }
    
    /// After the alert.
    func dismissActionFailure() {
        actionFailure = nil
    }
    
    /// Cuts a block reason to what the backend takes: 500 code points, not characters.
    static func limitedReason(_ reason: String) -> String {
        var length = 0
        return String(reason.prefix { character in
            length += character.unicodeScalars.count
            return length <= 500
        })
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
    
    /// Takes the server's limits, except for those changed since the last ones.
    private func show(_ newSettings: SelectPlatformSettings) {
        let limits: [WritableKeyPath<SelectPlatformSettings, Int?>] = [\.otpPerPhonePerHour, \.otpResendSeconds, \.otpMaxInvalidAttempts, \.contactsMatchDailyLimit]
        var shownSettings = newSettings
        for limit in limits where settings[keyPath: limit] != savedSettings[keyPath: limit] {
            shownSettings[keyPath: limit] = settings[keyPath: limit]
        }
        savedSettings = newSettings
        settings = shownSettings
    }
    
    private static func byRoomID(_ groups: [SelectGroupSummary]) -> [String: SelectGroupSummary] {
        Dictionary(groups.map { ($0.roomID, $0) }) { _, last in last }
    }
    
    private func updateNicks(of users: [SelectAdminUser]) {
        for user in users {
            nicks[user.userID] = user.nick
        }
    }
    
    private func replace(_ user: SelectAdminUser) {
        users = users.map { $0.userID == user.userID ? user : $0 }
    }
    
    private func finish<Value>(_ item: Item, _ result: Result<Value, SelectAPIError>, then onSuccess: (Value) -> Void) {
        switch result {
        case .success(let value):
            loadedItems.insert(item)
            failedItems.remove(item)
            onSuccess(value)
        case .failure(let error):
            // A request cancelled with its screen didn't fail.
            guard !Task.isCancelled else { return }
            MXLog.error("Failed loading \(item) for the management: \(error)")
            failedItems.insert(item)
        }
    }
    
    private func perform<Value>(_ action: () async -> Result<Value, SelectAPIError>,
                                then onSuccess: (Value) -> Void,
                                failureMessage: (SelectAPIError) -> String = { _ in SL10n.screenSelectGroupManagementFailed }) async -> Bool {
        runningActionCount += 1
        defer { runningActionCount -= 1 }
        switch await action() {
        case .success(let value):
            onSuccess(value)
            return true
        case .failure(let error):
            MXLog.error("Management action failed: \(error)")
            actionFailure = failureMessage(error)
            return false
        }
    }
}

/// The audit entries of one day.
struct SelectAuditDay: Identifiable {
    /// The start of the day.
    let id: Date
    /// «Сегодня», «14 дек.».
    let title: String
    var entries: [SelectAuditEntry]
}

extension SelectComplaintSummary {
    /// The reason in words; one this version doesn't know shows as the backend's code.
    var reasonTitle: String {
        SelectReportModel.Reason(rawValue: reason)?.title ?? reason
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
        case "user.superuser.grant": SL10n.screenSelectAuditUserSuperuserGrant
        case "user.superuser.revoke": SL10n.screenSelectAuditUserSuperuserRevoke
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

/// When something happened, as «Управление» shows it.
struct SelectManagementDate {
    /// «Сегодня», «Вчера», then «14 дек.»: the backend keeps the log for a year.
    let day: String
    /// «12:41».
    let time: String
    let isToday: Bool
    /// «сегодня», «14 дек.»: the day inside a sentence.
    private let inlineDay: String
    
    init(_ date: Date, now: Date) {
        time = date.formatted(date: .omitted, time: .shortened)
        isToday = Calendar.current.isDate(date, inSameDayAs: now)
        day = if isToday {
            SL10n.commonSelectToday
        } else if let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: now), Calendar.current.isDate(date, inSameDayAs: yesterday) {
            SL10n.commonSelectYesterday
        } else {
            date.formatted(.dateTime.day().month(.abbreviated))
        }
        // Names of months keep their case.
        inlineDay = [SL10n.commonSelectToday, SL10n.commonSelectYesterday].contains(day) ? day.localizedLowercase : day
    }
    
    /// «Сегодня, 12:41».
    var full: String {
        SL10n.commonSelectDateTime(day, time)
    }
    
    /// «сегодня, 12:41» after other words.
    var inline: String {
        SL10n.commonSelectDateTime(inlineDay, time)
    }
    
    /// «12:41» today, «Вчера, 21:37» before.
    var short: String {
        isToday ? time : full
    }
}
