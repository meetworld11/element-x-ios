//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The admin's groups (Figma «Список моих групп» 1:1013, 1:3428, `GET /me/groups`): a card opens the group's management,
/// its count of join requests — the requests.
struct SelectMyGroupsScreen: View {
    let apiClient: SelectAPIClientProtocol
    var mediaProvider: MediaProviderProtocol?
    let requests: SelectGroupRequestsModel
    let cities: SelectCitiesModel
    /// The groups before they load, for previews.
    var initialGroups: [SelectGroupSummary]?
    let onOpen: (SelectGroupSummary) -> Void
    let onOpenRequests: (SelectGroupSummary) -> Void
    let onCreateGroup: () -> Void
    
    /// Set from the start only in previews.
    @State var hasFailed = false
    @State private var loadedGroups: [SelectGroupSummary]?
    @State private var query = ""
    
    var body: some View {
        VStack(spacing: 0) {
            SelectNavigationBar(style: .largeTitle(SL10n.screenSelectTabMyGroups, action: nil))
            ScrollView {
                VStack(spacing: Spacing.s12) {
                    content
                }
                .padding(.horizontal, Spacing.s16)
                .padding(.bottom, Spacing.s16)
            }
            .scrollDismissesKeyboard(.interactively)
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
            .padding(.top, Spacing.s12)
            .padding(.bottom, Spacing.s16)
            .background(Color.select.bgScreen)
            .accessibilityIdentifier(SelectA11yIdentifiers.createGroup)
        }
        // Only for the back button of the next screen: the title on the screen is the bar above.
        .navigationTitle(SL10n.screenSelectTabMyGroups)
        // A large title of the hidden bar would still take part in the scroll and jerk its return.
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
        .task { await load() }
        .task { await cities.load() }
        .refreshable { await load(isRefreshing: true) }
    }
    
    @ViewBuilder
    private var content: some View {
        if let groups {
            if hasFailed {
                // The groups below are from the last successful load.
                SelectWarningBanner(text: "\(SL10n.screenSelectGroupsErrorTitle). \(SL10n.screenSelectGroupsErrorMessage)", style: .card)
            }
            if groups.isEmpty {
                // Near the title: the button below is the main thing here.
                SelectEmptyState(icon: .usersThree, message: SL10n.screenSelectMyGroupsEmptyMessage, size: .large)
                    .frame(maxWidth: .infinity)
                    .padding(.top, Spacing.s32 + Spacing.s20)
            } else {
                SelectSearchField(prompt: SL10n.screenSelectGroupManagementSearchGroups, text: $query)
                    .padding(.bottom, Spacing.s4)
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
    
    private var groups: [SelectGroupSummary]? {
        loadedGroups ?? initialGroups
    }
    
    private func card(_ group: SelectGroupSummary) -> some View {
        let requestCount = requests.requestCount(of: group.groupID)
        return HStack(alignment: .top, spacing: Spacing.s12) {
            SelectRemoteImage(url: group.cover, name: group.name, mediaProvider: mediaProvider, width: 56, height: 56)
            VStack(alignment: .leading, spacing: Spacing.s8) {
                Button { onOpen(group) } label: {
                    VStack(alignment: .leading, spacing: Spacing.s4) {
                        Text(group.name)
                            .font(.select.bodyEmphasis)
                            .foregroundStyle(.select.textPrimary)
                        Text([cities.city(group.cityID), SL10n.screenSelectGroupMembers(group.memberCount)].compactMap(\.self).joined(separator: " · "))
                            .font(.select.bodySecondary)
                            .foregroundStyle(.select.textSecondary)
                    }
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                if requestCount > 0 {
                    Button { onOpenRequests(group) } label: {
                        Text(SL10n.screenSelectMyGroupsRequests(requestCount))
                            .font(.select.bodySecondaryEmphasis)
                            .foregroundStyle(.select.accent)
                            .multilineTextAlignment(.leading)
                            .contentShape(Rectangle().inset(by: -Spacing.s12))
                    }
                }
            }
            .buttonStyle(.plain)
        }
        .padding(Spacing.s12)
        .selectCard()
        .contentShape(Rectangle())
        .onTapGesture { onOpen(group) }
    }
    
    private func filtered(_ groups: [SelectGroupSummary]) -> [SelectGroupSummary] {
        let query = query.trimmingCharacters(in: .whitespaces)
        return query.isEmpty ? groups : groups.filter { $0.name.localizedStandardContains(query) }
    }
    
    private func load(isRefreshing: Bool = false) async {
        switch await apiClient.myGroups() {
        case .success(let groups):
            loadedGroups = groups
            hasFailed = false
            await requests.load(groups, isRefreshing: isRefreshing)
        case .failure(let error):
            // Leaving the screen cancels the request, which isn't a failure to show on the way back.
            guard !Task.isCancelled else { return }
            MXLog.error("Failed loading my groups: \(error)")
            hasFailed = true
        }
    }
}

// MARK: - Previews

struct SelectMyGroupsScreen_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        screen(groups: [SelectGroupRequestsScreen_Previews.dinners, SelectGroupRequestsScreen_Previews.walks])
            .previewDisplayName("Groups")
        screen(groups: [SelectGroupRequestsScreen_Previews.dinners, SelectGroupRequestsScreen_Previews.walks], hasFailed: true)
            .previewDisplayName("Refresh failed")
        screen(groups: [])
            .previewDisplayName("Empty")
    }
    
    static func screen(groups: [SelectGroupSummary], hasFailed: Bool = false) -> some View {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.myGroupsReturnValue = hasFailed ? .failure(.network) : .success(groups)
        return NavigationStack {
            SelectMyGroupsScreen(apiClient: apiClient, mediaProvider: MediaProviderMock(.init()),
                                 requests: SelectGroupRequestsScreen_Previews.model(dinners: SelectGroupRequestsScreen_Previews.dinnerRequests, walks: []),
                                 cities: SelectGroupFixtures.citiesModel(apiClient: apiClient),
                                 initialGroups: groups, onOpen: { _ in }, onOpenRequests: { _ in }, onCreateGroup: { }, hasFailed: hasFailed)
        }
    }
}
