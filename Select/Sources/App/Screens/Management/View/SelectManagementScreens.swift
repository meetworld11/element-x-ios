//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The root of «Управление» (Figma «Главная управления»): open complaints, the sections, the latest actions.
struct SelectManagementHomeScreen: View {
    let model: SelectManagementModel
    let onOpen: (SelectManagementSection) -> Void
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s16) {
                HStack(spacing: Spacing.s12) {
                    tile(SL10n.screenSelectManagementComplaints, value: model.newComplaintCount)
                    tile(SL10n.screenSelectManagementActions, value: model.auditEntries.count)
                }
                VStack(spacing: 0) {
                    ForEach(SelectManagementSection.allCases, id: \.self) { section in
                        SelectListRow(title: section.title,
                                      accessory: section == .complaints && model.newComplaintCount > 0 ? .detail("\(model.newComplaintCount)") : .chevron) {
                            onOpen(section)
                        }
                    }
                }
                .managementCard()
                if !model.auditEntries.isEmpty {
                    Text(SL10n.screenSelectManagementRecent)
                        .font(.select.titleSection)
                    VStack(spacing: 0) {
                        ForEach(model.auditEntries.prefix(3), id: \.id, content: SelectAuditRow.init)
                    }
                    .managementCard()
                }
            }
            .padding(Spacing.s16)
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .navigationTitle(SL10n.screenSelectTabManagement)
        .navigationBarTitleDisplayMode(.large)
        .task { await model.loadDashboard() }
    }
    
    private func tile(_ title: String, value: Int) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            Text(title)
                .font(.select.caption)
                .foregroundStyle(.select.textSecondary)
            Text(value, format: .number)
                .font(.select.titleLarge)
                .foregroundStyle(.select.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s16)
        .managementCard()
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
}

/// Users and roles (Figma «Пользователи и роли»): search, the role filter, a role change or a block per user.
struct SelectManagementUsersScreen: View {
    @Bindable var model: SelectManagementModel
    @State private var editingUser: SelectAdminUser?
    @State private var blockingUser: SelectAdminUser?
    @State private var blockReason = ""
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s12) {
                SelectSearchField(prompt: SL10n.screenSelectManagementUsersSearch, text: $model.userQuery)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Spacing.s8) {
                        chip(SL10n.screenSelectManagementRoleAll, isSelected: model.roleFilter == nil) { model.roleFilter = nil }
                        ForEach(SelectPlatformRole.allCases, id: \.self) { role in
                            chip(role.title, isSelected: model.roleFilter == role) { model.roleFilter = role }
                        }
                    }
                }
                VStack(spacing: 0) {
                    ForEach(model.users, id: \.userID, content: row)
                }
                .managementCard()
            }
            .padding(Spacing.s16)
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .navigationTitle(SL10n.screenSelectManagementUsers)
        .task(id: "\(model.userQuery)|\(model.roleFilter?.rawValue ?? "")") {
            try? await Task.sleep(for: .milliseconds(model.userQuery.isEmpty ? 0 : 300))
            guard !Task.isCancelled else { return }
            await model.loadUsers()
        }
        .confirmationDialog(SL10n.screenSelectManagementChangeRole, isPresented: isEditing, presenting: editingUser) { user in
            ForEach(SelectSelfAssignedRole.allCases, id: \.self) { role in
                Button(SelectPlatformRole(rawValue: role.rawValue)?.title ?? role.rawValue) {
                    Task { await model.setRole(role, of: user) }
                }
            }
            if user.status == .blocked {
                Button(SL10n.actionSelectUnblock) { Task { await model.unblock(user) } }
            } else {
                Button(SL10n.actionSelectBlock, role: .destructive) {
                    blockReason = ""
                    blockingUser = user
                }
            }
        } message: { user in
            Text(SL10n.screenSelectManagementCurrentRole(user.nick ?? user.userID, user.role.title))
        }
        .alert(SL10n.screenSelectManagementBlockTitle, isPresented: isBlocking) {
            TextField(SL10n.screenSelectGroupManagementDeclineReason, text: $blockReason)
            Button(SL10n.actionSelectCancel, role: .cancel) { }
            Button(SL10n.actionSelectBlock, role: .destructive) {
                guard let user = blockingUser else { return }
                Task { await model.block(user, reason: blockReason) }
            }
        }
    }
    
    private func row(_ user: SelectAdminUser) -> some View {
        Button { editingUser = user } label: {
            HStack(spacing: Spacing.s12) {
                SelectAvatar(name: user.nick ?? "?", size: .list)
                VStack(alignment: .leading, spacing: Spacing.s4 / 2) {
                    Text(user.nick.map { "@\($0)" } ?? user.userID)
                        .font(.select.bodyEmphasis)
                        .foregroundStyle(.select.textPrimary)
                    Text([user.phone, user.status == .blocked ? SL10n.screenSelectManagementBlocked : nil].compactMap(\.self).joined(separator: " · "))
                        .font(.select.caption)
                        .foregroundStyle(user.status == .blocked ? .select.danger : .select.textSecondary)
                }
                Spacer(minLength: Spacing.s8)
                SelectRoleBadge(role: user.role.badge)
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s12)
        }
        .buttonStyle(.plain)
    }
    
    private func chip(_ title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .font(.select.captionEmphasis)
            .foregroundStyle(isSelected ? .select.textOnAccent : .select.textPrimary)
            .padding(.horizontal, Spacing.s12)
            .frame(minHeight: 32)
            .background(isSelected ? Color.select.accent : Color.select.bgSecondary, in: Capsule(style: .circular))
            .buttonStyle(.plain)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
    
    private var isEditing: Binding<Bool> {
        Binding { editingUser != nil } set: {
            if !$0 {
                editingUser = nil
            }
        }
    }
    
    private var isBlocking: Binding<Bool> {
        Binding { blockingUser != nil } set: {
            if !$0 {
                blockingUser = nil
            }
        }
    }
}

/// Complaints (Figma «Жалобы»): the reason, the attached messages, dismiss or block.
struct SelectManagementComplaintsScreen: View {
    let model: SelectManagementModel
    @State private var details: [String: SelectComplaint] = [:]
    
    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.s12) {
                if model.complaints.isEmpty {
                    SelectEmptyState(icon: .checkCircle, title: SL10n.screenSelectManagementComplaintsEmptyTitle, message: SL10n.screenSelectManagementComplaintsEmptyMessage)
                }
                ForEach(model.complaints, id: \.complaintID, content: card)
                Text(SL10n.screenSelectManagementComplaintsFootnote)
                    .font(.select.caption)
                    .foregroundStyle(.select.textSecondary)
            }
            .padding(Spacing.s16)
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .navigationTitle(SL10n.screenSelectManagementComplaints)
        .task { await model.loadComplaints() }
    }
    
    private func card(_ complaint: SelectComplaintSummary) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s8) {
            HStack(spacing: Spacing.s8) {
                Text(complaint.reason)
                    .font(.select.captionEmphasis)
                Spacer()
                Text(complaint.createdAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.select.caption)
                    .foregroundStyle(.select.textSecondary)
            }
            Text(SL10n.screenSelectManagementComplaintFrom(complaint.authorID, complaint.targetUserID))
                .font(.select.bodySecondary)
            if let messages = details[complaint.complaintID]?.messages, !messages.isEmpty {
                Text(SL10n.screenSelectManagementComplaintMessages(messages.count))
                    .font(.select.caption)
                    .foregroundStyle(.select.textSecondary)
                ForEach(messages, id: \.eventID) { message in
                    Text(message.body)
                        .font(.select.bodySecondary)
                        .padding(Spacing.s12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.select.bgSecondary, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                }
            }
            if complaint.status == .resolved {
                Text(SL10n.screenSelectManagementComplaintResolved)
                    .font(.select.captionEmphasis)
                    .foregroundStyle(.select.accent)
            } else {
                HStack(spacing: Spacing.s8) {
                    Button(SL10n.actionSelectDecline) {
                        Task { await model.resolve(complaint, resolution: "dismissed", blocksTarget: false) }
                    }
                    .buttonStyle(.select(.secondary, fillsWidth: true))
                    Button(SL10n.actionSelectBlock) {
                        Task { await model.resolve(complaint, resolution: "blocked", blocksTarget: true) }
                    }
                    .buttonStyle(.select(.danger, fillsWidth: true))
                }
            }
        }
        .padding(Spacing.s16)
        .managementCard()
        .task {
            if details[complaint.complaintID] == nil, let complaint = await model.complaint(complaint.complaintID) {
                details[complaint.complaintID] = complaint
            }
        }
    }
}

/// The audit log (Figma «Журнал действий»).
struct SelectManagementAuditLogScreen: View {
    let model: SelectManagementModel
    
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(model.auditEntries, id: \.id, content: SelectAuditRow.init)
            }
            .managementCard()
            .padding(Spacing.s16)
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .navigationTitle(SL10n.screenSelectManagementAuditLog)
        .task { await model.loadAuditLog() }
    }
}

/// Platform settings (Figma «Настройки платформы»): cities with their visibility, a new city, the limits.
struct SelectManagementSettingsScreen: View {
    @Bindable var model: SelectManagementModel
    @State private var isAddingCity = false
    @State private var newCityName = ""
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s12) {
                Text(SL10n.screenSelectManagementCities)
                    .font(.select.captionEmphasis)
                    .foregroundStyle(.select.textSecondary)
                VStack(spacing: 0) {
                    ForEach(model.cities, id: \.id) { city in
                        HStack(spacing: Spacing.s8) {
                            Text(city.name)
                                .font(.select.body)
                                .foregroundStyle(city.visible ? .select.textPrimary : .select.textSecondary)
                            Spacer()
                            Text(SL10n.screenSelectCityGroups(city.groupCount))
                                .font(.select.bodySecondary)
                                .foregroundStyle(.select.textSecondary)
                            Button {
                                Task { await model.setVisible(!city.visible, of: city) }
                            } label: {
                                Image(systemName: city.visible ? "eye" : "eye.slash")
                            }
                            .accessibilityLabel(city.visible ? SL10n.a11ySelectCityHide(city.name) : SL10n.a11ySelectCityShow(city.name))
                        }
                        .padding(.horizontal, Spacing.s16)
                        .frame(minHeight: 52)
                    }
                    Button { isAddingCity = true } label: {
                        Label(SL10n.actionSelectAddCity, systemImage: "plus.circle")
                            .font(.select.bodyEmphasis)
                            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                            .padding(.horizontal, Spacing.s16)
                    }
                    .accessibilityIdentifier(SelectA11yIdentifiers.addCity)
                }
                .managementCard()
                
                Text(SL10n.screenSelectManagementLimits)
                    .font(.select.captionEmphasis)
                    .foregroundStyle(.select.textSecondary)
                    .padding(.top, Spacing.s8)
                VStack(spacing: 0) {
                    limit(SL10n.screenSelectManagementLimitOtpPerHour, value: $model.settings.otpPerPhonePerHour)
                    limit(SL10n.screenSelectManagementLimitOtpResend, value: $model.settings.otpResendSeconds)
                    limit(SL10n.screenSelectManagementLimitOtpAttempts, value: $model.settings.otpMaxInvalidAttempts)
                    limit(SL10n.screenSelectManagementLimitContacts, value: $model.settings.contactsMatchDailyLimit)
                }
                .managementCard()
                Button(SL10n.actionSelectSave) { Task { await model.saveSettings() } }
                    .buttonStyle(.select(fillsWidth: true))
            }
            .padding(Spacing.s16)
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .navigationTitle(SL10n.screenSelectManagementSettings)
        .task { await model.loadSettings() }
        .alert(SL10n.actionSelectAddCity, isPresented: $isAddingCity) {
            TextField(SL10n.screenSelectManagementCityName, text: $newCityName)
            Button(SL10n.actionSelectCancel, role: .cancel) { }
            Button(SL10n.actionSelectAdd) {
                let name = newCityName
                newCityName = ""
                Task { await model.addCity(name: name) }
            }
        }
    }
    
    private func limit(_ title: String, value: Binding<Int?>) -> some View {
        HStack(spacing: Spacing.s8) {
            Text(title)
                .font(.select.body)
            Spacer()
            TextField("", value: value, format: .number)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 80)
        }
        .padding(.horizontal, Spacing.s16)
        .frame(minHeight: 52)
    }
}

/// An audit entry: what happened, to whom, when.
struct SelectAuditRow: View {
    let entry: SelectAuditEntry
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            Text([entry.action, entry.targetID].compactMap(\.self).joined(separator: ": "))
                .font(.select.bodySecondary)
                .foregroundStyle(.select.textPrimary)
            Text(entry.at.formatted(date: .abbreviated, time: .shortened))
                .font(.select.caption)
                .foregroundStyle(.select.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s12)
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

private extension View {
    func managementCard() -> some View {
        background(.select.bgCard, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }
}

// MARK: - Previews

struct SelectManagementScreens_Previews: PreviewProvider, TestablePreview {
    static let model = SelectManagementModel(apiClient: SelectAPIClientMock(.existingUser))
    
    static var previews: some View {
        NavigationStack {
            SelectManagementHomeScreen(model: model) { _ in }
        }
        .previewDisplayName("Home")
        NavigationStack {
            SelectManagementSettingsScreen(model: model)
        }
        .previewDisplayName("Settings")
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
            case .users: AnyView(SelectManagementUsersScreen(model: model))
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
