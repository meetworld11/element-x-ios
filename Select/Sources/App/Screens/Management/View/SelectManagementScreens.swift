//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The root of «Управление» (Figma «Главная управления» 1:1225): open complaints, the sections, the latest actions.
struct SelectManagementHomeScreen: View {
    let model: SelectManagementModel
    let onOpen: (SelectManagementSection) -> Void
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s24) {
                // Figma also counts groups, models and admins: the backend has no such numbers.
                HStack(spacing: Spacing.s12) {
                    tile(SL10n.screenSelectManagementComplaints, value: model.newComplaintCount)
                    tile(SL10n.screenSelectManagementActions, value: model.auditEntries.count)
                }
                .fixedSize(horizontal: false, vertical: true)
                VStack(spacing: 0) {
                    ForEach(SelectManagementSection.allCases, id: \.self) { section in
                        SelectListRow(title: section.title,
                                      icon: section.icon,
                                      accessory: section == .complaints && model.newComplaintCount > 0 ? .detail("\(model.newComplaintCount)") : .chevron) {
                            onOpen(section)
                        }
                    }
                }
                .selectCard()
                if !model.auditEntries.isEmpty {
                    VStack(alignment: .leading, spacing: Spacing.s12) {
                        Text(SL10n.screenSelectManagementRecent)
                            .font(.select.titleSection)
                            .foregroundStyle(.select.textPrimary)
                            .accessibilityAddTraits(.isHeader)
                        SelectCardRows(data: model.auditEntries.prefix(3), id: \.id) { entry in
                            SelectAuditRow(model: model, entry: entry)
                        }
                    }
                }
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s8)
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .navigationTitle(SL10n.screenSelectTabManagement)
        .navigationBarTitleDisplayMode(.large)
        .task { await model.loadDashboard() }
    }
    
    private func tile(_ title: String, value: Int) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s8) {
            Text(title)
                .font(.select.caption)
                .foregroundStyle(.select.textSecondary)
            Text(value, format: .number)
                .font(.select.titleScreen)
                .foregroundStyle(.select.textPrimary)
        }
        // As tall as its neighbour when the title wraps.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(Spacing.s16)
        .selectCard()
        .accessibilityElement(children: .combine)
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
}

/// The audit log (Figma «Журнал действий» 1:1514).
struct SelectManagementAuditLogScreen: View {
    let model: SelectManagementModel
    
    var body: some View {
        SelectNestedScreen(parentTitle: SL10n.screenSelectTabManagement, title: SL10n.screenSelectManagementAuditLog) {
            if !model.auditEntries.isEmpty {
                LazyVStack(spacing: 0) {
                    ForEach(model.auditEntries, id: \.id) { entry in
                        if entry.id != model.auditEntries.first?.id {
                            SelectDivider()
                        }
                        SelectAuditRow(model: model, entry: entry)
                    }
                }
                .selectCard()
            }
        }
        .task { await model.loadAuditLog() }
    }
}

/// An audit entry: what happened, to whom, when.
struct SelectAuditRow: View {
    let model: SelectManagementModel
    let entry: SelectAuditEntry
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            Text(model.text(of: entry))
                .font(.select.bodySecondary)
                .foregroundStyle(.select.textPrimary)
            Text(entry.at.selectManagementFormatted)
                .font(.select.caption)
                .foregroundStyle(.select.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s16)
        .accessibilityElement(children: .combine)
        .task { await model.loadNicks([entry.targetID].compactMap(\.self)) }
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
            SelectManagementHomeScreen(model: homeModel) { _ in }
        }
        .previewDisplayName("Home")
        NavigationStack {
            SelectManagementAuditLogScreen(model: model)
        }
        .previewDisplayName("Audit log")
    }
}

/// The texts and numbers of the «Управление» Figma frames, for previews.
@MainActor
enum SelectManagementFrames {
    static let cities = [SelectAdminCity(id: "moscow", name: "Москва", groupCount: 12, visible: true),
                         SelectAdminCity(id: "spb", name: "Санкт-Петербург", groupCount: 7, visible: true),
                         SelectAdminCity(id: "london", name: "Лондон", groupCount: 5, visible: true)]
    
    static let users = [user("olga", nick: "olga_sokol", phone: "+7 916 555-01-27", role: .admin),
                        user("anna", nick: "anna_smirnova", phone: "+7 916 555-04-18", role: .model),
                        user("igor", nick: "igor_lebedev", phone: "+7 916 555-06-52", role: .model)]
    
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
    
    private static let nicks = ["marina": "marina_bel", "vitaly": "vitaly_z", "denis": "denis_orlov", "kristina": "kris_lavrova", "olga": "olga_sokol", "anna": "anna_smirnova"]
    
    /// «Главная управления»: 7 complaints and one latest action.
    static func homeModel() -> SelectManagementModel {
        makeModel(complaints: (1...7).map { complaint("\($0)", reason: "spam", from: "denis", on: "kristina", at: date(day: 13, hour: 21, minute: 37)) },
                  auditEntries: Array(auditEntries.prefix(1)))
    }
    
    /// The frames of the sections.
    static func model() -> SelectManagementModel {
        makeModel(complaints: complaints, auditEntries: auditEntries)
    }
    
    /// A model that shows its content at once and gets the same from the backend.
    private static func makeModel(complaints: [SelectComplaintSummary], auditEntries: [SelectAuditEntry]) -> SelectManagementModel {
        let details = complaints.map { complaint in
            let messages = (messages[complaint.complaintID] ?? []).enumerated().map { index, body in
                SelectComplaintMessage(eventID: "$\(complaint.complaintID)\(index)", senderID: complaint.targetUserID, sentAt: complaint.createdAt, body: body)
            }
            return SelectComplaint(complaintID: complaint.complaintID, status: complaint.status, authorID: complaint.authorID, targetUserID: complaint.targetUserID,
                                   reason: complaint.reason, createdAt: complaint.createdAt, messages: messages, attachments: [])
        }
        let settings = SelectPlatformSettings(otpPerPhonePerHour: 5, otpResendSeconds: 60, otpMaxInvalidAttempts: 5, contactsMatchDailyLimit: 1000)
        
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.adminUsersQueryRoleStatusCursorLimitReturnValue = .success(SelectAdminUserPage(users: users))
        apiClient.adminComplaintsStatusCursorLimitReturnValue = .success(SelectComplaintPage(complaints: complaints))
        apiClient.adminAuditLogActorIDCursorLimitReturnValue = .success(SelectAuditLogPage(entries: auditEntries))
        apiClient.adminCitiesReturnValue = .success(cities)
        apiClient.adminSettingsReturnValue = .success(settings)
        return SelectManagementModel(apiClient: apiClient,
                                     content: .init(users: users,
                                                    complaints: complaints,
                                                    complaintDetails: Dictionary(uniqueKeysWithValues: details.map { ($0.complaintID, $0) }),
                                                    auditEntries: auditEntries,
                                                    cities: cities,
                                                    settings: settings,
                                                    nicks: Dictionary(uniqueKeysWithValues: nicks.map { ("@\($0.key):select.test", $0.value) })))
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
    
    /// The frames' time on a day long ago: a recent one would read «Сегодня» and change the next day.
    private static func date(day: Int, hour: Int, minute: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: 2026, month: 5, day: day, hour: hour, minute: minute)) ?? .distantPast
    }
}

/// The «Управление» tab: the home with its sections pushed.
@MainActor
enum SelectManagementTab {
    static func makeRoot(context: SelectSessionContext) -> NavigationStackCoordinator {
        let stack = NavigationStackCoordinator()
        let model = SelectManagementModel(apiClient: context.apiClient)
        let home = SelectManagementHomeScreen(model: model) { [weak stack] section in
            let screen = switch section {
            case .users:
                AnyView(SelectManagementUsersScreen(model: model) { user in
                    stack?.push(SelectHostingCoordinator(view: AnyView(SelectManagementUserScreen(model: model, user: user))))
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
