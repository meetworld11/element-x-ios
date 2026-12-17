//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The admin's groups (Figma «Список моих групп» 1:1013, 1:3428, `GET /me/groups`): a card opens the group's management.
struct SelectMyGroupsScreen: View {
    let apiClient: SelectAPIClientProtocol
    var mediaProvider: MediaProviderProtocol?
    let cities: SelectCitiesModel
    /// The groups before they load, for previews.
    var initialGroups: [SelectGroupSummary]?
    let onOpen: (SelectGroupSummary) -> Void
    let onCreateGroup: () -> Void
    
    @State private var loadedGroups: [SelectGroupSummary]?
    @State private var hasFailed = false
    @State private var query = ""
    
    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.s12) {
                if let groups {
                    if groups.isEmpty {
                        SelectEmptyState(icon: .usersThree, title: SL10n.screenSelectMyGroupsEmptyTitle, message: SL10n.screenSelectMyGroupsEmptyMessage)
                            .selectCenteredInScreen()
                    } else {
                        SelectSearchField(prompt: SL10n.screenSelectGroupManagementSearchGroups, text: $query)
                        ForEach(filtered(groups), id: \.groupID, content: card)
                    }
                } else if hasFailed {
                    SelectEmptyState(icon: .warningCircle, title: SL10n.screenSelectGroupsErrorTitle, message: SL10n.screenSelectGroupsErrorMessage)
                        .selectCenteredInScreen()
                } else {
                    ProgressView()
                        .padding(.top, Spacing.s32)
                }
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.bottom, Spacing.s16)
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            Button(action: onCreateGroup) {
                HStack(spacing: Spacing.s8) {
                    SelectIconView(.plus, size: 20)
                    Text(SL10n.actionSelectCreateGroup)
                }
            }
            .buttonStyle(.select(fillsWidth: true))
            .padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s12)
            .background(Color.select.bgScreen)
            .accessibilityIdentifier(SelectA11yIdentifiers.createGroup)
        }
        .navigationTitle(SL10n.screenSelectTabMyGroups)
        .navigationBarTitleDisplayMode(.large)
        .task { await load() }
        .task { await cities.load() }
        .refreshable { await load() }
    }
    
    private var groups: [SelectGroupSummary]? {
        loadedGroups ?? initialGroups
    }
    
    private func card(_ group: SelectGroupSummary) -> some View {
        Button { onOpen(group) } label: {
            HStack(alignment: .top, spacing: Spacing.s12) {
                SelectRemoteImage(url: group.cover, name: group.name, mediaProvider: mediaProvider, width: 56, height: 56)
                VStack(alignment: .leading, spacing: Spacing.s4) {
                    Text(group.name)
                        .font(.select.bodyEmphasis)
                        .foregroundStyle(.select.textPrimary)
                    Text([cities.city(group.cityID), SL10n.screenSelectGroupMembers(group.memberCount)].compactMap(\.self).joined(separator: " · "))
                        .font(.select.bodySecondary)
                        .foregroundStyle(.select.textSecondary)
                    Text(group.kind == .open ? SL10n.screenSelectGroupKindOpen : SL10n.screenSelectGroupKindClosedTitle)
                        .font(.select.bodySecondary)
                        .foregroundStyle(.select.textSecondary)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(Spacing.s12)
            .selectCard()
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
            loadedGroups = groups
        case .failure(let error):
            MXLog.error("Failed loading my groups: \(error)")
            hasFailed = true
        }
    }
}

// MARK: - Previews

struct SelectMyGroupsScreen_Previews: PreviewProvider, TestablePreview {
    static let walks = SelectGroupSummary(groupID: "walks", roomID: "!walks:select.test", kind: .closed, name: "Москва — утренние прогулки",
                                          cityID: "moscow", memberCount: 86, myStatus: .joined)
    
    static var previews: some View {
        screen(groups: [SelectGroupFixtures.figmaCatalogue[1], walks])
            .previewDisplayName("Groups")
        screen(groups: [])
            .previewDisplayName("Empty")
    }
    
    static func screen(groups: [SelectGroupSummary]) -> some View {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.myGroupsReturnValue = .success(groups)
        return NavigationStack {
            SelectMyGroupsScreen(apiClient: apiClient, mediaProvider: MediaProviderMock(.init()), cities: SelectGroupFixtures.citiesModel(apiClient: apiClient),
                                 initialGroups: groups, onOpen: { _ in }, onCreateGroup: { })
        }
    }
}
