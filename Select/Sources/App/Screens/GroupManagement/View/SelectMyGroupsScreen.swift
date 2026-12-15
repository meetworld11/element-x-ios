//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The admin's groups (Figma «Список моих групп», `GET /me/groups`): a card opens the group's management.
struct SelectMyGroupsScreen: View {
    let apiClient: SelectAPIClientProtocol
    let onOpen: (SelectGroupSummary) -> Void
    let onCreateGroup: () -> Void
    
    @State private var groups: [SelectGroupSummary]?
    @State private var hasFailed = false
    @State private var query = ""
    
    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.s12) {
                SelectSearchField(prompt: SL10n.screenSelectGroupManagementSearchGroups, text: $query)
                if let groups {
                    if groups.isEmpty {
                        SelectEmptyState(icon: .archive, title: SL10n.screenSelectMyGroupsEmptyTitle, message: SL10n.screenSelectMyGroupsEmptyMessage)
                    } else {
                        ForEach(filtered(groups), id: \.groupID, content: card)
                    }
                } else if hasFailed {
                    SelectEmptyState(icon: .warningCircle, title: SL10n.screenSelectGroupsErrorTitle, message: SL10n.screenSelectGroupsErrorMessage)
                } else {
                    ProgressView()
                        .padding(.top, Spacing.s32)
                }
            }
            .padding(Spacing.s16)
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            Button(action: onCreateGroup) {
                Label(SL10n.actionSelectCreateGroup, systemImage: "plus")
            }
            .buttonStyle(.select(fillsWidth: true))
            .padding(Spacing.s16)
            .accessibilityIdentifier(SelectA11yIdentifiers.createGroup)
        }
        .navigationTitle(SL10n.screenSelectTabMyGroups)
        .navigationBarTitleDisplayMode(.large)
        .task { await load() }
        .refreshable { await load() }
    }
    
    private func card(_ group: SelectGroupSummary) -> some View {
        Button { onOpen(group) } label: {
            HStack(alignment: .top, spacing: Spacing.s12) {
                SelectAvatar(name: group.name, size: .chatList)
                VStack(alignment: .leading, spacing: Spacing.s4) {
                    Text(group.name)
                        .font(.select.bodyEmphasis)
                        .foregroundStyle(.select.textPrimary)
                    Text(group.cardDetails)
                        .font(.select.bodySecondary)
                        .foregroundStyle(.select.textSecondary)
                }
                Spacer(minLength: 0)
            }
            .padding(Spacing.s16)
            .background(.select.bgCard, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        }
        .buttonStyle(.plain)
    }
    
    private func filtered(_ groups: [SelectGroupSummary]) -> [SelectGroupSummary] {
        let query = query.trimmingCharacters(in: .whitespaces)
        return query.isEmpty ? groups : groups.filter { $0.name.localizedStandardContains(query) }
    }
    
    private func load() async {
        switch await apiClient.myGroups() {
        case .success(let groups):
            self.groups = groups
        case .failure(let error):
            MXLog.error("Failed loading my groups: \(error)")
            hasFailed = true
        }
    }
}

// MARK: - Previews

struct SelectMyGroupsScreen_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        NavigationStack {
            SelectMyGroupsScreen(apiClient: SelectAPIClientMock(.existingUser), onOpen: { _ in }, onCreateGroup: { })
        }
    }
}
