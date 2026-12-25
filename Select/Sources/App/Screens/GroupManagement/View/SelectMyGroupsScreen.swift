//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The admin's groups (`GET /me/groups`): a row opens the group's management, the line above them the join requests of all.
struct SelectMyGroupsScreen: View {
    let apiClient: SelectAPIClientProtocol
    var mediaProvider: MediaProviderProtocol?
    let requests: SelectGroupRequestsModel
    let cities: SelectCitiesModel
    /// The groups before they load, for previews.
    var initialGroups: [SelectGroupSummary]?
    let onOpen: (SelectGroupSummary) -> Void
    let onOpenRequests: () -> Void
    let onCreateGroup: () -> Void
    
    /// Set from the start only in previews.
    @State var hasFailed = false
    @State private var loadedGroups: [SelectGroupSummary]?
    @State private var query = ""
    
    var body: some View {
        VStack(spacing: 0) {
            SelectNavigationBar(style: .title(SL10n.screenSelectTabMyGroups,
                                              action: .init(icon: .plus,
                                                            label: SL10n.actionSelectCreateGroup,
                                                            // An empty list has it on the button below the text.
                                                            accessibilityIdentifier: groups?.isEmpty == true ? "" : SelectA11yIdentifiers.createGroup,
                                                            perform: onCreateGroup)))
            ScrollView {
                VStack(spacing: Spacing.s16) {
                    content
                }
                .padding(.horizontal, Spacing.s16)
                .padding(.bottom, Spacing.s16)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Color.select.bgGrouped)
        // Only for the back button of the next screen: the title on the screen is the bar above.
        .navigationTitle(SL10n.screenSelectTabMyGroups)
        // A large title of the hidden bar would still take part in the scroll and jerk its return.
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .navigationBar)
        .task { await load() }
        .task { await cities.load() }
        .refreshable { await load(isRefreshing: true) }
    }
    
    @ViewBuilder
    private var content: some View {
        if let groups {
            if hasFailed {
                // The groups below are from the last successful load.
                SelectWarningBanner(text: SL10n.screenSelectGroupsErrorRefresh, style: .card(),
                                    action: .init(title: SL10n.actionSelectRetry) { Task { await load(isRefreshing: true) } })
            }
            if groups.isEmpty {
                empty
            } else {
                SelectSearchField(prompt: SL10n.screenSelectGroupManagementSearchGroups, text: $query, fill: .select.bgCard)
                requestsRow
                SelectCardRows(data: filtered(groups), id: \.groupID, isLazy: true, dividerInset: Spacing.s16 + 52 + Spacing.s12) { group in
                    SelectMyGroupRow(group: group,
                                     cityName: cities.cityName(group.cityID),
                                     requestCount: requests.requestCount(of: group.groupID),
                                     mediaProvider: mediaProvider) { onOpen(group) }
                }
            }
        } else if hasFailed {
            SelectManagementLoadError { await load() }
        } else {
            ProgressView()
                .padding(.top, Spacing.s32)
        }
    }
    
    private var empty: some View {
        VStack(spacing: Spacing.s24) {
            SelectEmptyState(icon: .usersThree, title: SL10n.screenSelectMyGroupsEmptyTitle, message: SL10n.screenSelectMyGroupsEmptyMessage,
                             size: .large, verticalPadding: 0)
            Button(action: onCreateGroup) {
                HStack(spacing: Spacing.s8) {
                    SelectIconView(.plus, size: 20)
                    Text(SL10n.actionSelectCreateGroup)
                }
            }
            .buttonStyle(.select(size: .medium))
            .accessibilityIdentifier(SelectA11yIdentifiers.createGroup)
        }
        .selectCenteredInScreen()
    }
    
    /// The requests of every group; only closed groups have any.
    @ViewBuilder
    private var requestsRow: some View {
        if !requests.groups.isEmpty {
            SelectListRow(title: SL10n.screenSelectGroupManagementRequests,
                          icon: .userPlus,
                          tint: .purple,
                          accessory: requests.requestCount > 0 ? .detail(requests.requestCount.formatted()) : .chevron) {
                onOpenRequests()
            }
            .selectCard()
        }
    }
    
    private var groups: [SelectGroupSummary]? {
        loadedGroups ?? initialGroups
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

/// A group with the number of its join requests.
private struct SelectMyGroupRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let group: SelectGroupSummary
    let cityName: String?
    let requestCount: Int
    let mediaProvider: MediaProviderProtocol?
    let action: () -> Void
    
    var body: some View {
        // The counter goes under the name at the accessibility sizes.
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s8)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
        Button(action: action) {
            HStack(spacing: Spacing.s12) {
                SelectRemoteImage(url: group.cover, name: group.name, mediaProvider: mediaProvider, width: 52, height: 52, isGroup: true)
                layout {
                    VStack(alignment: .leading, spacing: Spacing.s2) {
                        Text(group.name)
                            .font(.select.bodyEmphasis)
                            .foregroundStyle(.select.textPrimary)
                        Text([cityName, SL10n.screenSelectGroupMembers(group.memberCount)].compactMap(\.self).joined(separator: " · "))
                            .font(.select.caption)
                            .foregroundStyle(.select.textSecondary)
                    }
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if requestCount > 0 {
                        SelectCounter(count: requestCount)
                            .accessibilityLabel(SL10n.screenSelectMyGroupsRequests(requestCount))
                    }
                }
                SelectIconView(.caretRight, size: 16)
                    .foregroundStyle(.select.textSecondary)
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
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
                                 initialGroups: groups, onOpen: { _ in }, onOpenRequests: { }, onCreateGroup: { }, hasFailed: hasFailed)
        }
    }
}
