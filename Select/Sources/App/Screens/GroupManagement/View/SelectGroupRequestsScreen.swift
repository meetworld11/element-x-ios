//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The join requests of all the admin's groups with a filter by group (Figma «Запросы на вступление» 1:2516).
struct SelectGroupRequestsScreen: View {
    let model: SelectGroupRequestsModel
    let mediaProvider: MediaProviderProtocol?
    
    @State private var decliningItem: SelectGroupRequestsModel.Item?
    
    var body: some View {
        VStack(spacing: 0) {
            SelectNavigationBar(style: .largeTitle(SL10n.screenSelectGroupRequestsTitle, action: nil))
            SelectDivider()
            ScrollView {
                VStack(spacing: Spacing.s16) {
                    // One group has nothing to choose from.
                    if model.groups.count > 1 {
                        filter
                    }
                    requests
                        .padding(.horizontal, Spacing.s16)
                }
                .padding(.vertical, Spacing.s16)
            }
        }
        .background(Color.select.bgSecondary.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Color.select.bgScreen, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .disabled(model.isWorking)
        .selectBottomSheet(item: $decliningItem) { item in
            SelectDeclineRequestSheet(name: item.request.name) { reason in
                decliningItem = nil
                Task { await model.decline(item, reason: reason) }
            } onCancel: {
                decliningItem = nil
            }
        }
        .alert(SL10n.screenSelectGroupManagementFailed, isPresented: hasFailed) {
            Button(SL10n.actionSelectDone) { }
        }
    }
    
    private var hasFailed: Binding<Bool> {
        Binding { model.hasFailed && !model.isWorking } set: { _ in model.dismissFailure() }
    }
    
    private var filter: some View {
        ScrollViewReader { scrollView in
            ScrollView(.horizontal) {
                HStack(spacing: Spacing.s8) {
                    chip(SL10n.screenSelectGroupRequestsAll, groupID: nil)
                    ForEach(model.groups) { group in
                        chip(group.summary.name, groupID: group.id)
                            .id(group.id)
                    }
                }
            }
            // Unlike a padding, it also stays on the side of the group scrolled to.
            .contentMargins(.horizontal, Spacing.s16, for: .scrollContent)
            .scrollIndicators(.hidden)
            // The screen opens with the group of the tapped card, maybe past the edge.
            .onAppear {
                if let selectedGroupID = model.selectedGroupID {
                    scrollView.scrollTo(selectedGroupID, anchor: .leading)
                }
            }
        }
    }
    
    private func chip(_ title: String, groupID: String?) -> some View {
        let isSelected = model.selectedGroupID == groupID
        return Button { model.selectedGroupID = groupID } label: {
            Text(title)
                .font(.select.bodySecondaryEmphasis)
                .foregroundStyle(isSelected ? .select.textOnAccent : .select.textPrimary)
                .padding(.horizontal, Spacing.s16)
                .frame(minHeight: 40)
                .background(isSelected ? Color.select.accent : Color.select.bgSecondary, in: Capsule(style: .circular))
                .contentShape(Capsule(style: .circular))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
    
    @ViewBuilder
    private var requests: some View {
        let items = model.items
        if items.isEmpty {
            SelectEmptyState(icon: .userPlus, title: SL10n.screenSelectGroupManagementRequestsEmpty, titleFont: .select.bodyEmphasis)
                .selectCenteredInScreen()
        } else {
            LazyVStack(spacing: Spacing.s12) {
                ForEach(items) { item in
                    SelectGroupRequestCard(item: item, mediaProvider: mediaProvider) {
                        decliningItem = item
                    } onAccept: {
                        Task { await model.accept(item) }
                    }
                }
            }
        }
    }
}

/// A request: who asks, to which group and when, what they wrote, the answer.
private struct SelectGroupRequestCard: View {
    let item: SelectGroupRequestsModel.Item
    let mediaProvider: MediaProviderProtocol?
    let onDecline: () -> Void
    let onAccept: () -> Void
    
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    var body: some View {
        // The time goes under the group at the accessibility sizes.
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s4)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
        VStack(alignment: .leading, spacing: Spacing.s12) {
            HStack(spacing: Spacing.s12) {
                SelectRemoteImage(url: item.request.proxy.avatarURL, name: item.request.name, mediaProvider: mediaProvider, width: 48, height: 48)
                layout {
                    VStack(alignment: .leading, spacing: Spacing.s2) {
                        Text(item.request.name)
                            .font(.select.bodyEmphasis)
                            .foregroundStyle(.select.textPrimary)
                        Text(item.group.summary.name)
                            .font(.select.bodySecondary)
                            .foregroundStyle(.select.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if let timestamp = item.request.proxy.formattedTimestamp {
                        Text(timestamp)
                            .font(.select.caption)
                            .foregroundStyle(.select.textSecondary)
                    }
                }
            }
            .accessibilityElement(children: .combine)
            if let reason = item.request.quotedReason {
                Text(reason)
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textPrimary)
            }
            SelectButtonRow {
                Button(SL10n.actionSelectDecline, action: onDecline)
                    .buttonStyle(.select(.secondary, size: .compact, fillsWidth: true))
                Button(SL10n.actionSelectAccept, action: onAccept)
                    .buttonStyle(.select(size: .compact, fillsWidth: true))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s16)
        .selectCard()
    }
}

// MARK: - Previews

struct SelectGroupRequestsScreen_Previews: PreviewProvider, TestablePreview {
    static let dinners = SelectGroupFixtures.figmaCatalogue[1]
    static let walks = SelectGroupSummary(groupID: "walks", roomID: "!walks:select.test", kind: .closed, name: "Москва — утренние прогулки",
                                          cityID: "moscow", memberCount: 86, myStatus: .joined)
    static let dinnerRequests = [request("anna", "Анна Беляева", "10 мин назад", "Живу в центре, по пятницам ищу компанию для ужинов"),
                                 request("denis", "Денис Громов", "25 мин назад", "Переехал в Москву на прошлой неделе, хочу познакомиться с соседями"),
                                 request("olga", "Ольга Титова", "1 ч назад", "Готовлю по выходным и люблю рассказывать про рецепты. Хочу быть в компании")]
    static let walkRequests = [request("igor", "Игорь Смирнов", "вчера", "Работаю рядом с Тверской, знаю хорошие места для утренних прогулок")]
    
    static var previews: some View {
        screen(model(dinners: dinnerRequests, walks: walkRequests))
            .previewLayout(.fixed(width: 402, height: 1162))
            .previewDisplayName("Requests")
        screen(model(dinners: dinnerRequests, walks: walkRequests, selectedGroupID: walks.groupID))
            .previewDisplayName("One group")
        screen(model(dinners: [], walks: []))
            .previewDisplayName("Empty")
    }
    
    static func screen(_ model: SelectGroupRequestsModel) -> some View {
        NavigationStack {
            SelectGroupRequestsScreen(model: model, mediaProvider: MediaProviderMock(.init()))
        }
    }
    
    static func model(dinners dinnerRequests: [KnockRequestProxyMock], walks walkRequests: [KnockRequestProxyMock], selectedGroupID: String? = nil) -> SelectGroupRequestsModel {
        let model = SelectGroupRequestsModel(groupRooms: nil, ownUserID: "@alice:select.test",
                                             groups: [group(dinners, requests: dinnerRequests), group(walks, requests: walkRequests)])
        model.selectedGroupID = selectedGroupID
        return model
    }
    
    private static func group(_ summary: SelectGroupSummary, requests: [KnockRequestProxyMock]) -> SelectGroupRequestsModel.Group {
        let room = JoinedRoomProxyMock(.init(id: summary.roomID, name: summary.name, knockRequestsState: .loaded(requests), ownUserID: "@alice:select.test"))
        return .init(summary: summary,
                     management: SelectGroupManagementModel(roomProxy: room, ownUserID: "@alice:select.test", apiClient: nil, group: summary, groupRooms: nil))
    }
    
    private static func request(_ id: String, _ name: String, _ timestamp: String, _ reason: String) -> KnockRequestProxyMock {
        KnockRequestProxyMock(.init(eventID: "$\(id)", userID: "@\(id):select.test", displayName: name, timestamp: timestamp, reason: reason))
    }
}
