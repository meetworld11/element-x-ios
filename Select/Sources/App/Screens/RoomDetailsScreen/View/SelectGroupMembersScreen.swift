//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The people of a group for its members, opened from the group's details: everyone but the bot (AC-C18).
struct SelectGroupMembersScreen: View {
    let model: SelectGroupManagementModel
    let mediaProvider: MediaProviderProtocol?
    let onOpen: (SelectGroupManagementModel.Member) -> Void
    
    @State private var query = ""
    
    var body: some View {
        SelectNestedScreen(title: SL10n.screenSelectGroupManagementMembers) {
            SelectSearchField(prompt: SL10n.screenSelectGroupManagementSearch, text: $query, fill: .select.bgCard)
            SelectCardRows(data: model.members.filter(matching: query), id: \.id, isLazy: true, dividerInset: Spacing.s16 + 44 + Spacing.s12) { member in
                Button { onOpen(member) } label: {
                    MemberRow(member: member, mediaProvider: mediaProvider)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .task { await model.loadMembers() }
    }
}

/// A person with the role on the right; everyone else is just a member. At the accessibility sizes the role goes under the name.
private struct MemberRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let member: SelectGroupManagementModel.Member
    let mediaProvider: MediaProviderProtocol?
    
    var body: some View {
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout = isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s4)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
        HStack(spacing: Spacing.s12) {
            SelectRemoteImage(url: member.avatarURL, name: member.name, mediaProvider: mediaProvider, width: 44, height: 44)
            layout {
                Text(member.name)
                    .font(.select.body)
                    .foregroundStyle(.select.textPrimary)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if member.isAdmin {
                    SelectRoleBadge(role: .admin)
                } else if member.isModerator {
                    SelectRoleBadge(role: .moderator)
                }
            }
            if !isStacked {
                SelectIconView(.caretRight, size: 16)
                    .foregroundStyle(.select.textSecondary)
            }
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s8)
    }
}

/// Loads the group's room, then shows its members.
struct SelectGroupMembersSheet: View {
    let roomID: String
    let session: SelectSessionContext?
    let onOpen: (SelectGroupManagementModel.Member) -> Void
    let onClose: () -> Void
    
    @State private var model: SelectGroupManagementModel?
    @State private var hasFailed = false
    
    var body: some View {
        NavigationStack {
            Group {
                if let model {
                    SelectGroupMembersScreen(model: model, mediaProvider: session?.mediaProvider, onOpen: onOpen)
                } else if hasFailed {
                    SelectEmptyState(icon: .warningCircle, title: SL10n.screenSelectGroupsErrorTitle, message: SL10n.screenSelectGroupsErrorMessage)
                } else {
                    ProgressView()
                }
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    SelectHeaderButton(title: SL10n.actionSelectDone, action: onClose)
                }
            }
        }
        .task {
            guard model == nil else { return }
            guard let session, let room = await session.groupRooms?.room(roomID) else {
                hasFailed = true
                return
            }
            model = SelectGroupManagementModel(roomProxy: room, ownUserID: session.userID, apiClient: nil, group: nil, groupRooms: nil)
        }
    }
}

// MARK: - Previews

struct SelectGroupMembersScreen_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        NavigationStack {
            SelectGroupMembersScreen(model: SelectGroupManagementModel(roomProxy: SelectGroupFixtures.managedRoom(hasRequests: false), ownUserID: "@elena:select.test",
                                                                       apiClient: nil, group: nil, groupRooms: nil),
                                     mediaProvider: MediaProviderMock(.init())) { _ in }
        }
    }
}
