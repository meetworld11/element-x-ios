//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The root of «Управление»: the numbers, the sections, the latest actions.
struct SelectManagementHomeScreen: View {
    let model: SelectManagementModel
    var mediaProvider: MediaProviderProtocol?
    let onOpen: (SelectManagementSection) -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            SelectNavigationBar(style: .title(SL10n.screenSelectTabManagement, action: nil))
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s16) {
                    // The backend has no other numbers.
                    HStack(spacing: Spacing.s12) {
                        tile(SL10n.screenSelectManagementGroups, value: model.groupCount)
                        tile(SL10n.screenSelectManagementComplaints, value: model.openComplaintCount, isWaiting: (model.openComplaintCount ?? 0) > 0)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    if model.hasDashboardFailed {
                        SelectWarningBanner(text: SL10n.screenSelectGroupsErrorTitle, style: .card(),
                                            action: .init(title: SL10n.actionSelectRetry) { Task { await model.loadDashboard() } })
                    }
                    sections
                    if !model.auditEntries.isEmpty {
                        latestActions
                    }
                }
                .padding(.horizontal, Spacing.s16)
                .padding(.vertical, Spacing.s8)
            }
        }
        .background(Color.select.bgGrouped)
        // Only for the back button of the sections: the title on the screen is the bar above.
        .navigationTitle(SL10n.screenSelectTabManagement)
        // A large title of the hidden bar would still take part in the scroll and jerk its return.
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .navigationBar)
        .task { await model.loadDashboard() }
    }
    
    private func tile(_ title: String, value: Int?, isWaiting: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            Text(title)
                .font(.select.bodySecondary)
                .foregroundStyle(.select.textSecondary)
            Text(value?.formatted() ?? "—")
                .font(.select.titleScreen)
                .foregroundStyle(isWaiting ? .select.danger : .select.textPrimary)
        }
        // As tall as its neighbour when the title wraps.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(Spacing.s16)
        .selectCard()
        .accessibilityElement(children: .combine)
    }
    
    private var sections: some View {
        VStack(spacing: 0) {
            ForEach(SelectManagementSection.allCases, id: \.self) { section in
                SelectListRow(title: section.title,
                              icon: section.icon,
                              tint: section.tint,
                              accessory: accessory(of: section)) {
                    onOpen(section)
                }
            }
        }
        .selectCard()
    }
    
    private func accessory(of section: SelectManagementSection) -> SelectListRow.Accessory {
        if section == .complaints, let count = model.openComplaintCount, count > 0 {
            .detail(count.formatted())
        } else {
            .chevron
        }
    }
    
    private var latestActions: some View {
        VStack(spacing: Spacing.s8) {
            SelectSectionHeader(title: SL10n.screenSelectManagementRecent)
            SelectCardRows(data: model.auditEntries.prefix(3), id: \.id, dividerInset: Spacing.s16 + 40 + Spacing.s12) { entry in
                SelectLatestActionRow(model: model, entry: entry, mediaProvider: mediaProvider)
            }
        }
    }
}

/// An action on the home screen: what happened, to whom, when.
private struct SelectLatestActionRow: View {
    let model: SelectManagementModel
    let entry: SelectAuditEntry
    let mediaProvider: MediaProviderProtocol?
    
    var body: some View {
        let personID = model.personID(of: entry)
        HStack(spacing: Spacing.s12) {
            SelectRemoteImage(url: model.userProfiles.avatarURL(of: personID), name: model.name(of: personID), mediaProvider: mediaProvider, width: 40, height: 40)
            VStack(alignment: .leading, spacing: 0) {
                Text(entry.title)
                    .font(.select.body)
                    .foregroundStyle(.select.textPrimary)
                Text(verbatim: "\(model.target(of: entry) ?? model.name(of: entry.actorID)) · \(SelectManagementDate(entry.at, now: model.now()).inline)")
                    .font(.select.caption)
                    .foregroundStyle(.select.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s8)
        .frame(minHeight: 52)
        .accessibilityElement(children: .combine)
        .task { await model.loadNames([entry.actorID, entry.targetID].compactMap(\.self)) }
    }
}

enum SelectManagementSection: CaseIterable {
    case users
    case complaints
    case settings
    case auditLog
    
    var title: String {
        switch self {
        case .users: SL10n.screenSelectManagementUsers
        case .complaints: SL10n.screenSelectManagementComplaints
        case .settings: SL10n.screenSelectManagementSettings
        case .auditLog: SL10n.screenSelectManagementAuditLog
        }
    }
    
    var icon: SelectIcon {
        switch self {
        case .users: .usersThree
        case .complaints: .flag
        case .settings: .slidersHorizontal
        case .auditLog: .clockCounterClockwise
        }
    }
    
    var tint: SelectTint {
        switch self {
        case .users: .blue
        case .complaints: .pink
        case .settings: .grey
        case .auditLog: .purple
        }
    }
}

/// The audit log by day. No filters: the backend filters only by the actor.
struct SelectManagementAuditLogScreen: View {
    /// Of `SelectIconTile`, for the dividers.
    @ScaledMetric(relativeTo: .largeTitle) private var tileSize: CGFloat = 30
    
    let model: SelectManagementModel
    
    var body: some View {
        SelectNestedScreen(title: SL10n.screenSelectManagementAuditLogTitle) {
            if model.auditEntries.isEmpty, model.failedItems.contains(.auditLog) {
                SelectManagementLoadError { await model.loadAuditLog() }
            } else {
                ForEach(model.auditDays) { day in
                    VStack(spacing: Spacing.s8) {
                        SelectSectionHeader(title: day.title)
                        SelectCardRows(data: day.entries, id: \.id, isLazy: true, dividerInset: Spacing.s16 + tileSize + Spacing.s12) { entry in
                            SelectAuditRow(model: model, entry: entry)
                        }
                    }
                }
            }
        }
        .task { await model.loadAuditLog() }
    }
}

/// An audit entry: what happened, to whom, who did it, when.
private struct SelectAuditRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let model: SelectManagementModel
    let entry: SelectAuditEntry
    
    var body: some View {
        // The time goes under the names at the accessibility text sizes.
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s4))
            : AnyLayout(HStackLayout(spacing: Spacing.s12))
        HStack(spacing: Spacing.s12) {
            SelectIconTile(entry.icon, tint: entry.tint)
            layout {
                VStack(alignment: .leading, spacing: 0) {
                    Text(entry.title)
                        .font(.select.body)
                        .foregroundStyle(.select.textPrimary)
                    Text([model.target(of: entry), model.name(of: entry.actorID)].compactMap(\.self).joined(separator: " · "))
                        .font(.select.caption)
                        .foregroundStyle(.select.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(SelectManagementDate(entry.at, now: model.now()).time)
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textSecondary)
            }
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s8)
        .frame(minHeight: 52)
        .accessibilityElement(children: .combine)
        .task { await model.loadNames([entry.actorID, entry.targetID].compactMap(\.self)) }
    }
}

private extension SelectAuditEntry {
    var icon: SelectIcon {
        switch action {
        case "user.role" where details?["role"] != nil, "user.superuser.grant", "group.admin": .shieldCheck
        case "user.role", "user.superuser.revoke", "city.update": .pencilSimple
        case "user.block", "group.remove": .prohibit
        case "user.unblock": .lockSimpleOpen
        case "user.delete", "room.shutdown": .x
        case "group.create": .usersThree
        case "city.create": .plus
        case "settings.update": .slidersHorizontal
        case _ where action.hasPrefix("complaint."): .flag
        default: .info
        }
    }
    
    var tint: SelectTint {
        switch action {
        case "user.role" where details?["role"] != nil, "user.superuser.grant", "group.admin", "user.unblock": .green
        case "user.role", "user.superuser.revoke", "city.create", "city.update", "group.create": .blue
        case "user.block", "group.remove", "user.delete", "room.shutdown": .pink
        case _ where action.hasPrefix("complaint."): .purple
        default: .grey
        }
    }
}

extension SelectPlatformRole {
    var title: String {
        switch self {
        case .model: SL10n.commonRoleModel
        case .manager: SL10n.commonRoleManager
        case .admin: SL10n.commonRoleAdmin
        case .superuser: SL10n.commonRoleSuperuser
        }
    }
    
    var badge: SelectRoleBadge.Role {
        switch self {
        case .model: .model
        case .manager: .manager
        case .admin, .superuser: .admin
        }
    }
}

// MARK: - Previews

struct SelectManagementScreens_Previews: PreviewProvider, TestablePreview {
    static let homeModel = SelectManagementFrames.homeModel()
    static let model = SelectManagementFrames.model()
    
    static var previews: some View {
        NavigationStack {
            SelectManagementHomeScreen(model: homeModel, mediaProvider: MediaProviderMock(.init())) { _ in }
        }
        .previewDisplayName("Home")
        NavigationStack {
            SelectManagementHomeScreen(model: SelectManagementFixtures.failingModel(complaintsLoad: false)) { _ in }
        }
        .previewDisplayName("Home, not loaded")
        NavigationStack {
            SelectManagementAuditLogScreen(model: model)
        }
        .previewDisplayName("Audit log")
    }
}

/// The texts and numbers of the «Управление» previews.
enum SelectManagementFrames {
    static let cities = [SelectAdminCity(id: "moscow", name: "Москва", groupCount: 12, visible: true),
                         SelectAdminCity(id: "spb", name: "Санкт-Петербург", groupCount: 7, visible: true),
                         SelectAdminCity(id: "london", name: "Лондон", groupCount: 5, visible: true)]
    
    static let users = [user("olga", nick: "olga_sokol", phone: "+79165550127", role: .admin),
                        user("anna", nick: "anna_smirnova", phone: "+79165550418", role: .model),
                        user("igor", nick: "igor_lebedev", phone: "+79165550652", role: .model)]
    
    static let settings = SelectPlatformSettings(otpPerPhonePerHour: 5, otpResendSeconds: 60, otpMaxInvalidAttempts: 5, contactsMatchDailyLimit: 1000)
    
    private static let complaints = [complaint("minor", reason: "minor", from: "marina", on: "vitaly", at: date(day: 14, hour: 12, minute: 10)),
                                     complaint("spam", reason: "spam", from: "denis", on: "kristina", at: date(day: 13, hour: 21, minute: 37))]
    
    private static let messages = ["minor": ["Привет! Ужин сегодня в 21:00, есть два места", "«Мне 15, но меня пустят, если скажешь, что мне 18»"],
                                   "spam": ["Переводите деньги на карту, сверху будет бонус 30%", "Пишите мне лично, остальным не отвечаю"]]
    
    private static let auditEntries = [auditEntry("1", at: date(day: 14, hour: 12, minute: 41), action: "user.role", target: "@olga:select.test", details: ["role": .string("admin")]),
                                       auditEntry("2", at: date(day: 14, hour: 11, minute: 8), action: "user.block", target: "@denis:select.test"),
                                       // The backend can't take a role away: the closest entry is a role change without the new role.
                                       auditEntry("3", at: date(day: 14, hour: 9, minute: 52), action: "user.role", target: "@kristina:select.test"),
                                       auditEntry("4", at: date(day: 13, hour: 18, minute: 0), action: "user.role", target: "@anna:select.test", details: ["role": .string("model")]),
                                       auditEntry("5", at: date(day: 13, hour: 17, minute: 0), action: "settings.update")]
    
    private static let names = ["marina": "Марина Белова", "vitaly": "Виталий Зуев", "denis": "Денис Орлов", "kristina": "Кристина Лаврова",
                                "olga": "Ольга Соколова", "anna": "Анна Смирнова", "igor": "Игорь Лебедев", "maxim": "Максим Громов"]
    
    /// The groups the complaints come from, by complaint ID.
    private static let groups = ["minor": SelectGroupFixtures.closedGroup, "spam": SelectGroupFixtures.joinedGroup]
    
    /// The home screen: 7 complaints and one latest action.
    static func homeModel() -> SelectManagementModel {
        makeModel(complaints: (1...7).map { complaint("\($0)", reason: "spam", from: "denis", on: "kristina", at: date(day: 13, hour: 21, minute: 37)) },
                  auditEntries: Array(auditEntries.prefix(1)),
                  cities: [SelectAdminCity(id: "moscow", name: "Москва", groupCount: 96, visible: true)])
    }
    
    /// The sections.
    static func model() -> SelectManagementModel {
        makeModel(complaints: complaints, auditEntries: auditEntries)
    }
    
    /// The users with one role.
    static func filteredModel(role: SelectPlatformRole) -> SelectManagementModel {
        let model = makeModel(users: users.filter { $0.role == role }, complaints: complaints, auditEntries: auditEntries)
        model.roleFilter = role
        return model
    }
    
    /// A model that shows its content at once and gets the same from the backend.
    private static func makeModel(users: [SelectAdminUser] = SelectManagementFrames.users,
                                  complaints: [SelectComplaintSummary],
                                  auditEntries: [SelectAuditEntry],
                                  cities: [SelectAdminCity] = SelectManagementFrames.cities) -> SelectManagementModel {
        let details = complaints.map { complaint in
            let messages = (messages[complaint.complaintID] ?? []).enumerated().map { index, body in
                SelectComplaintMessage(eventID: "$\(complaint.complaintID)\(index)", senderID: complaint.targetUserID, sentAt: complaint.createdAt, body: body)
            }
            return SelectComplaint(complaintID: complaint.complaintID, status: complaint.status, authorID: complaint.authorID, targetUserID: complaint.targetUserID,
                                   reason: complaint.reason, createdAt: complaint.createdAt, roomID: groups[complaint.complaintID]?.roomID,
                                   messages: messages, attachments: [])
        }
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.adminUsersQueryRoleStatusCursorLimitReturnValue = .success(SelectAdminUserPage(users: users))
        apiClient.adminComplaintsStatusCursorLimitReturnValue = .success(SelectComplaintPage(complaints: complaints))
        apiClient.adminAuditLogActorIDCursorLimitReturnValue = .success(SelectAuditLogPage(entries: auditEntries))
        apiClient.adminCitiesReturnValue = .success(cities)
        apiClient.adminSettingsReturnValue = .success(settings)
        apiClient.groupsCityIDQueryCursorLimitReturnValue = .success(SelectGroupPage(groups: Array(groups.values)))
        let profiles = names.map { UserProfile(userID: "@\($0.key):select.test", displayName: $0.value, avatarURL: .mockMXCUserAvatar) }
        return SelectManagementModel(apiClient: apiClient,
                                     userProfiles: SelectUserProfiles(profiles: profiles),
                                     content: .init(users: users,
                                                    complaints: complaints,
                                                    complaintDetails: Dictionary(uniqueKeysWithValues: details.map { ($0.complaintID, $0) }),
                                                    auditEntries: auditEntries,
                                                    cities: cities,
                                                    settings: settings,
                                                    groups: Array(groups.values))) { date(day: 14, hour: 15, minute: 0) }
    }
    
    private static func user(_ id: String, nick: String, phone: String, role: SelectPlatformRole) -> SelectAdminUser {
        SelectAdminUser(userID: "@\(id):select.test", nick: nick, phone: phone, cityID: "moscow", role: role, status: .active, createdAt: date(day: 1, hour: 12, minute: 0))
    }
    
    private static func complaint(_ id: String, reason: String, from author: String, on target: String, at date: Date) -> SelectComplaintSummary {
        SelectComplaintSummary(complaintID: id, status: .new, authorID: "@\(author):select.test", targetUserID: "@\(target):select.test", reason: reason, createdAt: date)
    }
    
    private static func auditEntry(_ id: String, at date: Date, action: String, target: String? = nil, details: [String: SelectJSONValue]? = nil) -> SelectAuditEntry {
        SelectAuditEntry(id: id, at: date, actorID: "@maxim:select.test", action: action, targetID: target, details: details)
    }
    
    /// The previews' times; the model's «now» is the same day, so that they read «Сегодня» and «Вчера» on any day.
    private static func date(day: Int, hour: Int, minute: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: 2026, month: 5, day: day, hour: hour, minute: minute)) ?? .distantPast
    }
}

/// The «Управление» tab: the home with its sections pushed.
enum SelectManagementTab {
    static func makeRoot(context: SelectSessionContext) -> NavigationStackCoordinator {
        let stack = NavigationStackCoordinator()
        let model = SelectManagementModel(apiClient: context.apiClient, userProfiles: context.userProfiles)
        let home = SelectManagementHomeScreen(model: model, mediaProvider: context.mediaProvider) { [weak stack] section in
            let screen = switch section {
            case .users:
                AnyView(SelectManagementUsersScreen(model: model, mediaProvider: context.mediaProvider) { user in
                    let screen = SelectManagementUserScreen(model: model, user: user, mediaProvider: context.mediaProvider)
                    stack?.push(SelectHostingCoordinator(view: AnyView(screen)))
                })
            case .complaints: AnyView(SelectManagementComplaintsScreen(model: model))
            case .settings: AnyView(SelectManagementSettingsScreen(model: model))
            case .auditLog: AnyView(SelectManagementAuditLogScreen(model: model))
            }
            stack?.push(SelectHostingCoordinator(view: screen))
        }
        stack.setRootCoordinator(SelectHostingCoordinator(view: AnyView(home)))
        return stack
    }
}
