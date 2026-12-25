//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Users and roles (Figma «Пользователи и роли» 1:1311): search, the role filter, a row opens the user's card.
struct SelectManagementUsersScreen: View {
    @Bindable var model: SelectManagementModel
    var mediaProvider: MediaProviderProtocol?
    let onOpen: (SelectAdminUser) -> Void
    
    @State private var isFiltering = false
    
    var body: some View {
        SelectNestedScreen(title: SL10n.screenSelectManagementUsers, spacing: Spacing.s12) {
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
            if model.failedItems.contains(.users) {
                SelectManagementLoadError { await model.loadUsers() }
            } else if model.users.isEmpty, model.loadedItems.contains(.users) {
                SelectEmptyState(icon: .magnifyingGlass, title: SL10n.screenSelectGroupsNotFoundTitle, message: SL10n.screenSelectManagementUsersNotFoundMessage)
                    .selectCenteredInScreen()
            } else {
                SelectCardRows(data: model.users, id: \.userID) { user in
                    SelectManagementUserRow(model: model, user: user, mediaProvider: mediaProvider) { onOpen(user) }
                }
            }
        }
        .task(id: "\(model.userQuery)|\(model.roleFilter?.rawValue ?? "")") {
            try? await Task.sleep(for: .milliseconds(model.userQuery.isEmpty ? 0 : 300))
            guard !Task.isCancelled else { return }
            await model.loadUsers()
        }
        .selectSheet(isPresented: $isFiltering) {
            SelectUserFiltersSheet(role: model.roleFilter) { role in
                model.roleFilter = role
                isFiltering = false
            }
        }
    }
}

/// A person in the list. Figma's groups aren't in the backend's answer: the phone is in their place.
private struct SelectManagementUserRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let model: SelectManagementModel
    let user: SelectAdminUser
    let mediaProvider: MediaProviderProtocol?
    let action: () -> Void
    
    var body: some View {
        // Side by side, names and phones would break in the middle of a word at the accessibility text sizes.
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s8)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
        Button(action: action) {
            layout {
                SelectRemoteImage(url: model.userProfiles.avatarURL(of: user.userID), name: model.initialsName(of: user), mediaProvider: mediaProvider, width: 48, height: 48)
                details
                SelectRoleBadge(role: user.role.badge)
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    
    private var details: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(model.name(of: user.userID))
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
    }
}

/// A user's card (Figma «Пользователи: карточка» 1:3849): the role and the city, changing the role, blocking.
/// The user's groups aren't in the backend's answer.
struct SelectManagementUserScreen: View {
    let model: SelectManagementModel
    let mediaProvider: MediaProviderProtocol?
    private let openedUser: SelectAdminUser
    
    @State private var isChangingRole = false
    @State private var isBlocking = false
    
    init(model: SelectManagementModel, user: SelectAdminUser, mediaProvider: MediaProviderProtocol? = nil) {
        self.model = model
        self.mediaProvider = mediaProvider
        openedUser = user
    }
    
    /// The list's copy has the changes made here.
    private var user: SelectAdminUser {
        model.users.first { $0.userID == openedUser.userID } ?? openedUser
    }
    
    var body: some View {
        SelectNestedScreen(title: SL10n.screenSelectManagementUsers, spacing: Spacing.s12) {
            VStack(alignment: .leading, spacing: Spacing.s16) {
                SelectManagementUserHeader(model: model, user: user, mediaProvider: mediaProvider)
                VStack(spacing: 0) {
                    SelectDivider()
                    SelectManagementUserDetail(title: SL10n.screenSelectManagementUserRole) { SelectRoleBadge(role: user.role.badge, isNeutral: true, isLarge: true) }
                    if let city = model.cityName(user.cityID) {
                        SelectManagementUserDetail(title: SL10n.screenSelectManagementUserCity) { Text(city) }
                    }
                    if let reason = user.blockedReason, user.status == .blocked {
                        SelectManagementUserDetail(title: SL10n.screenSelectManagementUserBlockReason) { Text(reason) }
                    }
                }
                actions
                    .padding(.top, Spacing.s4)
            }
            .padding(Spacing.s16)
            .selectCard()
        }
        .selectSheet(isPresented: $isChangingRole) {
            SelectChangeRoleSheet(user: user, name: model.name(of: user.userID), isWorking: model.isWorking) { role in
                Task {
                    if await model.setRole(role, of: user) {
                        isChangingRole = false
                    }
                }
            } onCancel: {
                isChangingRole = false
            }
            .selectManagementSheet(model)
        }
        .selectSheet(isPresented: $isBlocking) {
            SelectBlockUserSheet(isWorking: model.isWorking) { reason in
                Task {
                    if await model.block(user, reason: reason) {
                        isBlocking = false
                    }
                }
            } onCancel: {
                isBlocking = false
            }
            .selectManagementSheet(model)
        }
        .selectManagementFailureAlert(model, isCovered: isChangingRole || isBlocking)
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
                    .buttonStyle(.select(.secondary, size: .compact, isLoading: model.isWorking, fillsWidth: true))
            } else {
                Button(SL10n.actionSelectBlock) { isBlocking = true }
                    .buttonStyle(.select(.danger, size: .compact, fillsWidth: true))
            }
        }
    }
}

/// The photo, the name and the nick, one under another at the accessibility text sizes.
private struct SelectManagementUserHeader: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let model: SelectManagementModel
    let user: SelectAdminUser
    let mediaProvider: MediaProviderProtocol?
    
    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s8)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
        layout {
            SelectRemoteImage(url: model.userProfiles.avatarURL(of: user.userID), name: model.initialsName(of: user), mediaProvider: mediaProvider, width: 64, height: 64)
            VStack(alignment: .leading, spacing: 0) {
                title
                // Without a name the nick is already above.
                if let nick = user.nick, model.userProfiles.name(of: user.userID) != nil {
                    Text("@\(nick)")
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
        .accessibilityElement(children: .combine)
    }
    
    @ViewBuilder
    private var title: some View {
        let text = Text(model.name(of: user.userID))
            .font(.select.titleSection)
            .foregroundStyle(.select.textPrimary)
        // A nick is one word: a long one shrinks rather than breaks.
        if dynamicTypeSize.isAccessibilitySize, user.nick != nil, model.userProfiles.name(of: user.userID) == nil {
            text
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        } else {
            text
        }
    }
}

/// A line of the user's card, the value under the title at the accessibility text sizes.
private struct SelectManagementUserDetail<Value: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let title: String
    @ViewBuilder let value: Value
    
    var body: some View {
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout = isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s4)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
        VStack(spacing: 0) {
            layout {
                Text(title)
                    .foregroundStyle(.select.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                value
                    .foregroundStyle(.select.textPrimary)
                    .multilineTextAlignment(isStacked ? .leading : .trailing)
            }
            .font(.select.body)
            .padding(.vertical, Spacing.s12)
            .frame(minHeight: 50)
            SelectDivider()
        }
        .accessibilityElement(children: .combine)
    }
}

private extension SelectManagementModel {
    /// For the initials without a photo: the name, or the nick without its «@».
    func initialsName(of user: SelectAdminUser) -> String {
        userProfiles.name(of: user.userID) ?? user.nick ?? "?"
    }
}

private extension SelectAdminUser {
    /// The phone that wraps as a whole.
    var unbrokenPhone: String? {
        phone.map(SelectPhoneNumber.display(e164:))?.replacing(" ", with: "\u{00A0}").replacing("-", with: "\u{2011}")
    }
}

// MARK: - Sheets

/// The users' filter (Figma «Пользователи: фильтры» 1:3906): one role, as the backend takes. It has no city filter.
struct SelectUserFiltersSheet: View {
    private static let roles: [SelectPlatformRole] = [.model, .admin, .manager]
    
    let onApply: (SelectPlatformRole?) -> Void
    @State private var role: SelectPlatformRole?
    
    init(role: SelectPlatformRole?, onApply: @escaping (SelectPlatformRole?) -> Void) {
        self.onApply = onApply
        _role = State(initialValue: role)
    }
    
    var body: some View {
        SelectBottomSheet(title: SL10n.screenSelectManagementFiltersTitle, titleFont: .select.titleSection) {
            VStack(spacing: Spacing.s8) {
                SelectSectionHeader(title: SL10n.screenSelectManagementFiltersRole, style: .captionEmphasis, leadingPadding: 0)
                    .textCase(.uppercase)
                VStack(spacing: 0) {
                    option(SL10n.screenSelectManagementFiltersAll, role: nil)
                    ForEach(Self.roles, id: \.self) { role in
                        option(role.title, role: role)
                    }
                }
                .selectCard()
            }
            .padding(.vertical, Spacing.s4)
            SelectButtonRow {
                Button(SL10n.actionSelectReset) { onApply(nil) }
                    .buttonStyle(.select(.secondary, fillsWidth: true))
                Button(SL10n.actionSelectShow) { onApply(role) }
                    .buttonStyle(.select(fillsWidth: true))
            }
        }
    }
    
    private func option(_ title: String, role: SelectPlatformRole?) -> some View {
        SelectListRow(title: title, accessory: .checkbox(isChecked: self.role == role), minHeight: 48) { self.role = role }
    }
}

/// Picks a new platform role (Figma «Пользователи и роли», the sheet 1:1371). Taking the role away isn't in the backend.
struct SelectChangeRoleSheet: View {
    let user: SelectAdminUser
    let name: String
    let isWorking: Bool
    let onConfirm: (SelectSelfAssignedRole) -> Void
    let onCancel: () -> Void
    
    @State private var role: SelectSelfAssignedRole?
    
    init(user: SelectAdminUser,
         name: String,
         isWorking: Bool = false,
         onConfirm: @escaping (SelectSelfAssignedRole) -> Void,
         onCancel: @escaping () -> Void) {
        self.user = user
        self.name = name
        self.isWorking = isWorking
        self.onConfirm = onConfirm
        self.onCancel = onCancel
        _role = State(initialValue: SelectSelfAssignedRole(rawValue: user.role.rawValue))
    }
    
    var body: some View {
        SelectBottomSheet(title: SL10n.screenSelectManagementChangeRole,
                          message: SL10n.screenSelectManagementCurrentRole(name, user.role.title),
                          titleFont: .select.titleSection) {
            VStack(spacing: 0) {
                ForEach(SelectSelfAssignedRole.allCases, id: \.self) { option in
                    SelectListRow(title: SelectPlatformRole(rawValue: option.rawValue)?.title ?? option.rawValue, accessory: .radio(isSelected: role == option), minHeight: 48) {
                        role = option
                    }
                }
            }
            .selectCard()
            VStack(spacing: 0) {
                Button(SL10n.actionSelectConfirm) {
                    // The sheet opens on the current role: confirming it changes nothing.
                    if let role, role.rawValue != user.role.rawValue {
                        onConfirm(role)
                    } else {
                        onCancel()
                    }
                }
                .buttonStyle(.select(isLoading: isWorking, fillsWidth: true))
                .disabled(role == nil)
                Button(SL10n.actionSelectCancel, action: onCancel)
                    .buttonStyle(.select(.text, fillsWidth: true))
            }
            .padding(.top, Spacing.s4)
        }
    }
}

/// Blocks a user with the reason they will read; the backend requires one.
struct SelectBlockUserSheet: View {
    let isWorking: Bool
    let onBlock: (String) -> Void
    let onCancel: () -> Void
    
    @State private var reason: String
    
    /// `reason` is what the field starts with, e.g. the reason of a complaint.
    init(reason: String = "", isWorking: Bool = false, onBlock: @escaping (String) -> Void, onCancel: @escaping () -> Void) {
        self.isWorking = isWorking
        self.onBlock = onBlock
        self.onCancel = onCancel
        _reason = State(initialValue: SelectManagementModel.limitedReason(reason))
    }
    
    var body: some View {
        SelectBottomSheet(title: SL10n.screenSelectManagementBlockTitle) {
            SelectTextArea(placeholder: SL10n.screenSelectGroupManagementDeclineReason, text: $reason, lineLimit: 3...5)
                .onChange(of: reason) { reason = SelectManagementModel.limitedReason(reason) }
            VStack(spacing: Spacing.s8) {
                Button(SL10n.actionSelectBlock) { onBlock(reason) }
                    .buttonStyle(.select(.danger, isLoading: isWorking, fillsWidth: true))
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
    static let mediaProvider = MediaProviderMock(.init())
    
    static var previews: some View {
        NavigationStack {
            SelectManagementUsersScreen(model: model, mediaProvider: mediaProvider) { _ in }
        }
        .previewDisplayName("Users")
        NavigationStack {
            SelectManagementUsersScreen(model: blockedModel) { _ in }
        }
        .previewDisplayName("Users, blocked")
        NavigationStack {
            SelectManagementUsersScreen(model: SelectManagementFixtures.emptyModel()) { _ in }
        }
        .previewDisplayName("Users, not found")
        NavigationStack {
            SelectManagementUsersScreen(model: SelectManagementFixtures.failingModel()) { _ in }
        }
        .previewDisplayName("Users, not loaded")
        NavigationStack {
            SelectManagementUserScreen(model: model, user: SelectManagementFrames.users[0], mediaProvider: mediaProvider)
        }
        .previewDisplayName("User")
        NavigationStack {
            SelectManagementUserScreen(model: blockedModel, user: SelectManagementFixtures.users[2])
        }
        .previewDisplayName("User, blocked")
        SelectUserFiltersSheet(role: .model) { _ in }
            .previewLayout(.sizeThatFits)
            .previewDisplayName("Filters")
        SelectChangeRoleSheet(user: SelectManagementFrames.users[0], name: "Ольга Соколова", onConfirm: { _ in }, onCancel: { })
            .previewLayout(.sizeThatFits)
            .previewDisplayName("Role")
        SelectBlockUserSheet(onBlock: { _ in }, onCancel: { })
            .previewLayout(.sizeThatFits)
            .previewDisplayName("Block")
    }
}
