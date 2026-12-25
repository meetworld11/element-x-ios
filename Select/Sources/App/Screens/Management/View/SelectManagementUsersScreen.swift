//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Users and roles: search, the role filter, a row opens the user's card.
struct SelectManagementUsersScreen: View {
    @Bindable var model: SelectManagementModel
    var mediaProvider: MediaProviderProtocol?
    let onOpen: (SelectAdminUser) -> Void
    
    /// The backend takes one role and has no other filter.
    private var chips: [SelectChips<SelectPlatformRole?>.Chip] {
        [.init(value: nil, title: SL10n.screenSelectManagementRoleAll),
         .init(value: .model, title: SL10n.screenSelectManagementRoleModels),
         .init(value: .manager, title: SL10n.screenSelectManagementRoleManagers),
         .init(value: .admin, title: SL10n.screenSelectManagementRoleAdmins)]
    }
    
    var body: some View {
        SelectNestedScreen(title: SL10n.screenSelectManagementUsers, spacing: Spacing.s12) {
            SelectSearchField(prompt: SL10n.screenSelectManagementUsersSearch, text: $model.userQuery, fill: .select.bgCard)
            SelectChips(chips: chips, selection: $model.roleFilter, fill: .select.bgCard)
                // From edge to edge of the screen.
                .padding(.horizontal, -Spacing.s16)
            if model.failedItems.contains(.users) {
                SelectManagementLoadError { await model.loadUsers() }
            } else if model.users.isEmpty, model.loadedItems.contains(.users) {
                SelectEmptyState(icon: .magnifyingGlass, title: SL10n.screenSelectGroupsNotFoundTitle, message: SL10n.screenSelectManagementUsersNotFoundMessage,
                                 tone: .neutral)
                    .selectCenteredInScreen()
            } else {
                SelectCardRows(data: model.users, id: \.userID, dividerInset: Spacing.s16 + 44 + Spacing.s12) { user in
                    SelectManagementUserRow(model: model, user: user, mediaProvider: mediaProvider) { onOpen(user) }
                }
            }
        }
        .task(id: "\(model.userQuery)|\(model.roleFilter?.rawValue ?? "")") {
            try? await Task.sleep(for: .milliseconds(model.userQuery.isEmpty ? 0 : 300))
            guard !Task.isCancelled else { return }
            await model.loadUsers()
        }
    }
}

/// A person in the list.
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
                SelectRemoteImage(url: model.userProfiles.avatarURL(of: user.userID), name: model.initialsName(of: user), mediaProvider: mediaProvider, width: 44, height: 44)
                details
                SelectRoleBadge(role: user.role.badge)
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    
    private var details: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(model.name(of: user.userID))
                .font(.select.bodyEmphasis)
                .foregroundStyle(.select.textPrimary)
            if user.status == .blocked {
                Text(SL10n.screenSelectManagementBlocked)
                    .font(.select.caption)
                    .foregroundStyle(.select.danger)
            }
            Text([model.cityName(user.cityID), user.unbrokenPhone].compactMap(\.self).joined(separator: " · "))
                .font(.select.caption)
                .foregroundStyle(.select.textSecondary)
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A user's card: the role, which a tap changes, the city, blocking apart from them.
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
        SelectNestedScreen(title: SL10n.screenSelectManagementUser) {
            SelectManagementUserHeader(model: model, user: user, mediaProvider: mediaProvider)
            VStack(spacing: 0) {
                // The backend gives and takes the superuser role only on the server.
                if user.role == .superuser {
                    SelectManagementUserDetail(title: SL10n.screenSelectManagementUserRole, value: user.role.title)
                } else {
                    SelectListRow(title: SL10n.screenSelectManagementUserRole, accessory: .detail(user.role.title)) { isChangingRole = true }
                }
                if let city = model.cityName(user.cityID) {
                    SelectManagementUserDetail(title: SL10n.screenSelectManagementUserCity, value: city)
                }
                if let reason = user.blockedReason, user.status == .blocked {
                    SelectManagementUserDetail(title: SL10n.screenSelectManagementUserBlockReason, value: reason)
                }
            }
            .selectCard()
            blocking
                .selectCard()
                .disabled(model.isWorking)
        }
        .selectSheet(isPresented: $isChangingRole, background: .select.bgGrouped) {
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
        .selectSheet(isPresented: $isBlocking, background: .select.bgGrouped) {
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
    
    @ViewBuilder
    private var blocking: some View {
        if user.status == .blocked {
            SelectListRow(title: SL10n.actionSelectUnblock, style: .accent) { Task { await model.unblock(user) } }
        } else {
            SelectListRow(title: SL10n.actionSelectBlock, style: .danger) { isBlocking = true }
        }
    }
}

/// The photo, the name and the nick, as in a profile.
private struct SelectManagementUserHeader: View {
    let model: SelectManagementModel
    let user: SelectAdminUser
    let mediaProvider: MediaProviderProtocol?
    
    var body: some View {
        let name = model.userProfiles.name(of: user.userID)
        VStack(spacing: Spacing.s4) {
            SelectRemoteImage(url: model.userProfiles.avatarURL(of: user.userID), name: model.initialsName(of: user), mediaProvider: mediaProvider, width: 112, height: 112)
                .padding(.bottom, Spacing.s4)
            Text(model.name(of: user.userID))
                .font(.select.titleScreen)
                .foregroundStyle(.select.textPrimary)
                // A nick is one word: a long one shrinks rather than breaks.
                .lineLimit(name == nil ? 1 : nil)
                .minimumScaleFactor(name == nil ? 0.5 : 1)
            // Without a name the nick is already above.
            if let nick = user.nick, name != nil {
                Text(verbatim: "@\(nick)")
                    .font(.select.body)
                    .foregroundStyle(.select.textSecondary)
            }
            if user.status == .blocked {
                SelectManagementTag(title: SL10n.screenSelectManagementBlocked, isDanger: true)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

/// A line of the user's card that doesn't change here, the value under the title at the accessibility text sizes.
private struct SelectManagementUserDetail: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let title: String
    let value: String
    
    var body: some View {
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout = isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s4)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
        VStack(spacing: 0) {
            layout {
                Text(title)
                    .font(.select.body)
                    .foregroundStyle(.select.textPrimary)
                    .layoutPriority(isStacked ? 0 : 1)
                Text(value)
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textSecondary)
                    .multilineTextAlignment(isStacked ? .leading : .trailing)
                    .frame(maxWidth: .infinity, alignment: isStacked ? .leading : .trailing)
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s8)
            .frame(minHeight: 51)
            SelectDivider()
                .padding(.leading, Spacing.s16)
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

/// Picks a new platform role. Taking the role away isn't in the backend.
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
        SelectBottomSheet(title: SL10n.screenSelectManagementRoleTitle,
                          message: SL10n.screenSelectManagementCurrentRole(name, user.role.title),
                          isForm: true,
                          cancel: onCancel,
                          confirm: .init(title: SL10n.actionSelectDone, isEnabled: role != nil && !isWorking, perform: confirm)) {
            VStack(spacing: 0) {
                ForEach(SelectSelfAssignedRole.allCases, id: \.self) { option in
                    SelectListRow(title: SelectPlatformRole(rawValue: option.rawValue)?.title ?? option.rawValue, accessory: .radio(isSelected: role == option)) {
                        role = option
                    }
                }
            }
            .selectCard()
        }
    }
    
    /// The sheet opens on the current role: confirming it changes nothing.
    private func confirm() {
        if let role, role.rawValue != user.role.rawValue {
            onConfirm(role)
        } else {
            onCancel()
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
        SelectBottomSheet(title: SL10n.actionSelectBlock, isForm: true, cancel: onCancel) {
            SelectTextArea(placeholder: SL10n.screenSelectGroupManagementDeclineReason, text: $reason, lineLimit: 3...5, fill: .select.bgCard)
                .onChange(of: reason) { reason = SelectManagementModel.limitedReason(reason) }
            Button(SL10n.actionSelectBlock) { onBlock(reason) }
                .buttonStyle(.select(.danger, isLoading: isWorking, fillsWidth: true))
                .disabled(reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }
}

// MARK: - Previews

struct SelectManagementUsersScreen_Previews: PreviewProvider, TestablePreview {
    static let model = SelectManagementFrames.model()
    static let filteredModel = SelectManagementFrames.filteredModel(role: .model)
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
        NavigationStack {
            SelectManagementUsersScreen(model: filteredModel, mediaProvider: mediaProvider) { _ in }
        }
        .previewDisplayName("Filters")
        SelectChangeRoleSheet(user: SelectManagementFrames.users[0], name: "Ольга Соколова", onConfirm: { _ in }, onCancel: { })
            .previewLayout(.sizeThatFits)
            .previewDisplayName("Role")
        SelectBlockUserSheet(onBlock: { _ in }, onCancel: { })
            .previewLayout(.sizeThatFits)
            .previewDisplayName("Block")
    }
}
