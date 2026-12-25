//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The people of a group for its members, opened from «Информация о группе» (Figma 1:3232): everyone but the bot (AC-C18).
struct SelectGroupMembersScreen: View {
    let model: SelectGroupManagementModel
    let mediaProvider: MediaProviderProtocol?
    let onOpen: (SelectGroupManagementModel.Member) -> Void
    
    @State private var query = ""
    
    var body: some View {
        SelectNestedScreen(title: SL10n.screenSelectGroupManagementMembers) {
            SelectSearchField(prompt: SL10n.screenSelectGroupManagementSearch, text: $query)
            SelectCardRows(data: model.members.filter(matching: query), id: \.id, isLazy: true) { member in
                Button { onOpen(member) } label: {
                    SelectGroupMemberRow(member: member, subtitle: member.roleTitle, mediaProvider: mediaProvider) {
                        SelectGroupMemberChevron()
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .task { await model.loadMembers() }
    }
}

/// The arrow at the end of a row; at the accessibility sizes it would take a line of its own.
private struct SelectGroupMemberChevron: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    var body: some View {
        if !dynamicTypeSize.isAccessibilitySize {
            SelectIconView(.caretRight, size: 16)
                .foregroundStyle(.select.textSecondary)
        }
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
