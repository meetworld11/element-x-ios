//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Users and roles (Figma «Пользователи и роли» 1:1311): search, the role filter, a row opens the user's card.
struct SelectManagementUsersScreen: View {
    @Bindable var model: SelectManagementModel
    let onOpen: (SelectAdminUser) -> Void
    
    @State private var isFiltering = false
    
    var body: some View {
        SelectNestedScreen(parentTitle: SL10n.screenSelectTabManagement, title: SL10n.screenSelectManagementUsers) {
            SelectSearchField(prompt: SL10n.screenSelectManagementUsersSearch, text: $model.userQuery)
            Button { isFiltering = true } label: {
                Text(model.roleFilter.map { SL10n.screenSelectManagementRoleFilter($0.title) } ?? SL10n.screenSelectManagementRoleAll)
                    .font(.select.captionEmphasis)
                    .foregroundStyle(.select.textOnAccent)
                    .padding(.horizontal, Spacing.s12)
                    .frame(minHeight: 36)
                    .background(.select.accent, in: Capsule(style: .circular))
            }
            .buttonStyle(.plain)
            if !model.users.isEmpty {
                SelectCardRows(data: model.users, id: \.userID, row: row)
            }
        }
        .task(id: "\(model.userQuery)|\(model.roleFilter?.rawValue ?? "")") {
            try? await Task.sleep(for: .milliseconds(model.userQuery.isEmpty ? 0 : 300))
            guard !Task.isCancelled else { return }
            await model.loadUsers()
        }
        .selectBottomSheet(isPresented: $isFiltering) {
            SelectUserFiltersSheet(role: model.roleFilter) { role in
                model.roleFilter = role
                isFiltering = false
            }
        }
    }
    
    private func row(_ user: SelectAdminUser) -> some View {
        Button { onOpen(user) } label: {
            HStack(spacing: Spacing.s12) {
                SelectAvatar(name: user.nick ?? "?", size: .userList)
                VStack(alignment: .leading, spacing: 0) {
                    Text(user.title)
                        .font(.select.bodyEmphasis)
                        .foregroundStyle(.select.textPrimary)
                    Text([model.cityName(user.cityID), user.unbrokenPhone].compactMap(\.self).joined(separator: " · "))
                        .font(.select.caption)
                        .foregroundStyle(.select.textSecondary)
                    if user.status == .blocked {
                        Text(SL10n.screenSelectManagementBlocked)
                            .font(.select.caption)
                            .foregroundStyle(.select.danger)
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                SelectRoleBadge(role: user.role.badge)
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// A user's card (Figma «Пользователи: карточка» 1:3849): the role and the city, changing the role, blocking.
/// The user's groups aren't in the backend's answer.
struct SelectManagementUserScreen: View {
    let model: SelectManagementModel
    private let openedUser: SelectAdminUser
    
    @State private var isChangingRole = false
    @State private var isBlocking = false
    
    init(model: SelectManagementModel, user: SelectAdminUser) {
        self.model = model
        openedUser = user
    }
    
    /// The list's copy has the changes made here.
    private var user: SelectAdminUser {
        model.users.first { $0.userID == openedUser.userID } ?? openedUser
    }
    
    var body: some View {
        SelectNestedScreen(parentTitle: SL10n.screenSelectTabManagement, title: SL10n.screenSelectManagementUsers) {
            VStack(alignment: .leading, spacing: Spacing.s16) {
                HStack(spacing: Spacing.s12) {
                    SelectAvatar(name: user.nick ?? "?", size: .settings)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(user.title)
                            .font(.select.titleSection)
                            .foregroundStyle(.select.textPrimary)
                        if let phone = user.phone {
                            Text(SelectPhoneNumber.display(e164: phone))
                                .font(.select.bodySecondary)
                                .foregroundStyle(.select.textSecondary)
                        }
                        if user.status == .blocked {
                            Text(SL10n.screenSelectManagementBlocked)
                                .font(.select.bodySecondaryEmphasis)
                                .foregroundStyle(.select.danger)
                        }
                    }
                }
                VStack(spacing: 0) {
                    SelectDivider()
                    detail(SL10n.screenSelectManagementUserRole) { SelectRoleBadge(role: user.role.badge, isNeutral: true) }
                    if let city = model.cityName(user.cityID) {
                        detail(SL10n.screenSelectManagementUserCity) { Text(city) }
                    }
                    if let reason = user.blockedReason, user.status == .blocked {
                        detail(SL10n.screenSelectManagementUserBlockReason) { Text(reason) }
                    }
                }
                actions
            }
            .padding(Spacing.s16)
            .selectCard()
        }
        .selectBottomSheet(isPresented: $isChangingRole) {
            SelectChangeRoleSheet(user: user) { role in
                isChangingRole = false
                Task { await model.setRole(role, of: user) }
            } onCancel: {
                isChangingRole = false
            }
        }
        .selectBottomSheet(isPresented: $isBlocking) {
            SelectBlockUserSheet { reason in
                isBlocking = false
                Task { await model.block(user, reason: reason) }
            } onCancel: {
                isBlocking = false
            }
        }
    }
    
    private func detail(_ title: String, @ViewBuilder value: () -> some View) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: Spacing.s12) {
                Text(title)
                    .foregroundStyle(.select.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                value()
                    .foregroundStyle(.select.textPrimary)
                    .multilineTextAlignment(.trailing)
            }
            .font(.select.body)
            .frame(minHeight: 52)
            SelectDivider()
        }
        .accessibilityElement(children: .combine)
    }
    
    private var actions: some View {
        SelectButtonRow {
            // The backend gives and takes the superuser role only on the server.
            if user.role != .superuser {
                Button(SL10n.screenSelectManagementChangeRole) { isChangingRole = true }
                    .buttonStyle(.select(size: .compact, fillsWidth: true))
            }
            if user.status == .blocked {
                Button(SL10n.actionSelectUnblock) { Task { await model.unblock(user) } }
                    .buttonStyle(.select(.secondary, size: .compact, fillsWidth: true))
            } else {
                Button(SL10n.actionSelectBlock) { isBlocking = true }
                    .buttonStyle(.select(.danger, size: .compact, fillsWidth: true))
            }
        }
    }
}

private extension SelectAdminUser {
    var title: String {
        nick.map { "@\($0)" } ?? userID
    }
    
    /// The phone that wraps as a whole.
    var unbrokenPhone: String? {
        phone.map(SelectPhoneNumber.display(e164:))?.replacing(" ", with: "\u{00A0}").replacing("-", with: "\u{2011}")
    }
}

// MARK: - Sheets

/// The users' filter (Figma «Пользователи: фильтры» 1:3906): one role, as the backend takes. It has no city filter.
struct SelectUserFiltersSheet: View {
    let onApply: (SelectPlatformRole?) -> Void
    @State private var role: SelectPlatformRole?
    
    init(role: SelectPlatformRole?, onApply: @escaping (SelectPlatformRole?) -> Void) {
        self.onApply = onApply
        _role = State(initialValue: role)
    }
    
    var body: some View {
        SelectBottomSheet(title: SL10n.screenSelectManagementFiltersTitle) {
            VStack(spacing: Spacing.s8) {
                SelectSectionHeader(title: SL10n.screenSelectManagementFiltersRole)
                    .textCase(.uppercase)
                VStack(spacing: 0) {
                    option(SL10n.screenSelectManagementFiltersAll, role: nil)
                    ForEach(SelectPlatformRole.allCases, id: \.self) { role in
                        option(role.title, role: role)
                    }
                }
                .selectCard()
            }
            SelectButtonRow {
                Button(SL10n.actionSelectReset) { onApply(nil) }
                    .buttonStyle(.select(.secondary, fillsWidth: true))
                Button(SL10n.actionSelectShow) { onApply(role) }
                    .buttonStyle(.select(fillsWidth: true))
            }
        }
    }
    
    private func option(_ title: String, role: SelectPlatformRole?) -> some View {
        SelectListRow(title: title, accessory: .radio(isSelected: self.role == role)) { self.role = role }
    }
}

/// Picks a new platform role (Figma «Пользователи и роли», the sheet 1:1371). Taking the role away isn't in the backend.
struct SelectChangeRoleSheet: View {
    let user: SelectAdminUser
    let onConfirm: (SelectSelfAssignedRole) -> Void
    let onCancel: () -> Void
    
    @State private var role: SelectSelfAssignedRole?
    
    init(user: SelectAdminUser, onConfirm: @escaping (SelectSelfAssignedRole) -> Void, onCancel: @escaping () -> Void) {
        self.user = user
        self.onConfirm = onConfirm
        self.onCancel = onCancel
        _role = State(initialValue: SelectSelfAssignedRole(rawValue: user.role.rawValue))
    }
    
    var body: some View {
        SelectBottomSheet(title: SL10n.screenSelectManagementChangeRole, message: SL10n.screenSelectManagementCurrentRole(user.title, user.role.title)) {
            VStack(spacing: 0) {
                ForEach(SelectSelfAssignedRole.allCases, id: \.self) { option in
                    SelectListRow(title: SelectPlatformRole(rawValue: option.rawValue)?.title ?? option.rawValue, accessory: .radio(isSelected: role == option)) {
                        role = option
                    }
                }
            }
            .selectCard()
            VStack(spacing: Spacing.s4) {
                Button(SL10n.actionSelectConfirm) {
                    if let role {
                        onConfirm(role)
                    }
                }
                .buttonStyle(.select(fillsWidth: true))
                .disabled(role == nil || role?.rawValue == user.role.rawValue)
                Button(SL10n.actionSelectCancel, action: onCancel)
                    .buttonStyle(.select(.text, fillsWidth: true))
            }
        }
    }
}

/// Blocks a user with the reason they will read; the backend requires one.
struct SelectBlockUserSheet: View {
    let onBlock: (String) -> Void
    let onCancel: () -> Void
    
    @State private var reason = ""
    
    var body: some View {
        SelectBottomSheet(title: SL10n.screenSelectManagementBlockTitle) {
            SelectTextArea(placeholder: SL10n.screenSelectGroupManagementDeclineReason, text: $reason, lineLimit: 3...5)
            VStack(spacing: Spacing.s8) {
                Button(SL10n.actionSelectBlock) { onBlock(reason) }
                    .buttonStyle(.select(.danger, fillsWidth: true))
                    .disabled(reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                Button(SL10n.actionSelectCancel, action: onCancel)
                    .buttonStyle(.select(.secondary, fillsWidth: true))
            }
        }
    }
}

// MARK: - Previews

struct SelectManagementUsersScreen_Previews: PreviewProvider, TestablePreview {
    static let model = SelectManagementFrames.model()
    static let blockedModel = SelectManagementFixtures.model()
    
    static var previews: some View {
        NavigationStack {
            SelectManagementUsersScreen(model: model) { _ in }
        }
        .previewDisplayName("Users")
        NavigationStack {
            SelectManagementUsersScreen(model: blockedModel) { _ in }
        }
        .previewDisplayName("Users, blocked")
        NavigationStack {
            SelectManagementUserScreen(model: model, user: SelectManagementFrames.users[0])
        }
        .previewDisplayName("User")
        SelectUserFiltersSheet(role: .model) { _ in }
            .previewLayout(.sizeThatFits)
            .previewDisplayName("Filters")
        SelectChangeRoleSheet(user: SelectManagementFrames.users[0], onConfirm: { _ in }, onCancel: { })
            .previewLayout(.sizeThatFits)
            .previewDisplayName("Role")
        SelectBlockUserSheet(onBlock: { _ in }, onCancel: { })
            .previewLayout(.sizeThatFits)
            .previewDisplayName("Block")
    }
}
