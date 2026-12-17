//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The root of the «Группы» tab (Figma «Каталог групп»): the city chip, the search and the group cards.
///
/// A card opens its group's room: the upstream flow shows the group before joining (our `JoinRoomScreen`)
/// or the chat. «Вступить» on an open group's card joins on the way.
struct SelectGroupsCatalogScreen: View {
    let runtime: SelectRuntime
    @State var catalog: SelectGroupsCatalogModel
    @State var cities: SelectCitiesModel
    var onCreateGroup: (() -> Void)?
    var onMyRequests: () -> Void
    
    @State private var isPickingCity = false
    
    var body: some View {
        ScrollView {
            LazyVStack(spacing: Spacing.s12) {
                filters
                content
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.bottom, Spacing.s16)
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .navigationTitle(SL10n.screenSelectTabGroups)
        .navigationBarTitleDisplayMode(.large)
        .toolbar { toolbar }
        .sheet(isPresented: $isPickingCity) {
            SelectCityPickerSheet(model: cities)
        }
        .task(id: TaskID(cityID: cities.selectedCityID, query: catalog.query)) {
            // The search waits for the typing to pause.
            if !catalog.query.isEmpty {
                try? await Task.sleep(for: .milliseconds(300))
                guard !Task.isCancelled else { return }
            }
            await catalog.reload(cityID: cities.selectedCityID)
        }
        .task {
            await cities.load()
            if !cities.names.isEmpty {
                runtime.cityNames = cities.names
            }
        }
    }
    
    private struct TaskID: Equatable {
        let cityID: String?
        let query: String
    }
    
    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button(SL10n.screenSelectMyRequestsTitle, action: onMyRequests)
                .accessibilityIdentifier(SelectA11yIdentifiers.myRequests)
        }
        if let onCreateGroup {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: onCreateGroup) {
                    SelectIconView(.plusCircle, size: 24)
                }
                .accessibilityLabel(SL10n.actionSelectCreateGroup)
                .accessibilityIdentifier(SelectA11yIdentifiers.createGroup)
            }
        }
    }
    
    private var filters: some View {
        VStack(alignment: .leading, spacing: Spacing.s12) {
            Button { isPickingCity = true } label: {
                HStack(spacing: Spacing.s4) {
                    Text(cities.selectedCityName)
                        .font(.select.bodySecondaryEmphasis)
                    SelectIconView(.caretDown, size: 16)
                }
                .foregroundStyle(.select.textPrimary)
                .padding(.horizontal, Spacing.s12)
                .frame(minHeight: 40)
                .background(.select.bgSecondary, in: Capsule(style: .circular))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(SelectA11yIdentifiers.cityChip)
            
            SelectSearchField(prompt: SL10n.screenSelectGroupsSearch, text: $catalog.query)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    @ViewBuilder
    private var content: some View {
        switch catalog.state {
        case .loading where catalog.groups.isEmpty:
            ProgressView()
                .padding(.top, Spacing.s32)
        case .failed:
            SelectEmptyState(icon: .warningCircle, title: SL10n.screenSelectGroupsErrorTitle, message: SL10n.screenSelectGroupsErrorMessage)
                .selectCenteredInScreen()
        default:
            if catalog.groups.isEmpty {
                emptyState
                    .selectCenteredInScreen()
            } else {
                ForEach(catalog.groups, id: \.groupID) { group in
                    SelectGroupCard(title: group.name,
                                    description: group.description ?? "",
                                    details: group.cardDetails,
                                    coverURL: group.cover,
                                    mediaProvider: runtime.sessionContext?.mediaProvider,
                                    status: group.cardStatus) {
                        open(group, joining: group.cardStatus == .join)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { open(group, joining: false) }
                    .task { await catalog.loadMore(after: group, cityID: cities.selectedCityID) }
                }
            }
        }
    }
    
    @ViewBuilder
    private var emptyState: some View {
        if !catalog.query.isEmpty {
            SelectEmptyState(icon: .magnifyingGlass, title: SL10n.screenSelectGroupsNotFoundTitle, message: SL10n.screenSelectGroupsNotFoundMessage)
        } else if cities.selectedCityID != nil {
            SelectEmptyState(icon: .usersThree, title: SL10n.screenSelectGroupsEmptyCityTitle)
        } else {
            SelectEmptyState(icon: .usersThree, title: SL10n.screenSelectGroupsEmptyTitle, message: SL10n.screenSelectGroupsEmptyMessage)
        }
    }
    
    private func open(_ group: SelectGroupSummary, joining: Bool) {
        runtime.knownGroups[group.roomID] = group
        if joining {
            runtime.pendingJoinRoomID = group.roomID
        }
        runtime.openRoute?(.room(roomID: group.roomID, via: []))
    }
}

// MARK: - Previews

struct SelectGroupsCatalogScreen_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        screen(groups: SelectGroupFixtures.figmaCatalogue)
            .previewLayout(.fixed(width: 402, height: 1306))
            .previewDisplayName("Groups")
        screen(groups: [])
            .previewDisplayName("Empty city")
        screen(groups: [], query: "йога")
            .previewDisplayName("Not found")
        screen(groups: SelectGroupFixtures.figmaCatalogue) { }
            .previewDisplayName("Admin")
    }
    
    static func screen(groups: [SelectGroupSummary], query: String = "", onCreateGroup: (() -> Void)? = nil) -> some View {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.groupsCityIDQueryCursorLimitReturnValue = .success(SelectGroupPage(groups: groups))
        let runtime = SelectRuntime()
        runtime.startSession(SelectSessionContext(userID: "@alice:select.test", apiClient: apiClient, mediaProvider: MediaProviderMock(.init())))
        return NavigationStack {
            SelectGroupsCatalogScreen(runtime: runtime,
                                      catalog: SelectGroupsCatalogModel(apiClient: apiClient, page: .init(cityID: "moscow", query: query, groups: groups)),
                                      cities: SelectGroupFixtures.citiesModel(apiClient: apiClient, selectedCityID: "moscow"),
                                      onCreateGroup: onCreateGroup) { }
        }
    }
}
