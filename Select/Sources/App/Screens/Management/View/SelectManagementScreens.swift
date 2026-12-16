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
    static let model = SelectManagementFixtures.model()
    
    static var previews: some View {
        NavigationStack {
            SelectManagementHomeScreen(model: model) { _ in }
        }
        .previewDisplayName("Home")
        NavigationStack {
            SelectManagementAuditLogScreen(model: model)
        }
        .previewDisplayName("Audit log")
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
