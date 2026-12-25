//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The join requests of all the admin's groups with a filter by group.
struct SelectGroupRequestsScreen: View {
    @Bindable var model: SelectGroupRequestsModel
    let mediaProvider: MediaProviderProtocol?
    /// Opens the profile of someone who asks to join.
    var onOpenProfile: ((String) -> Void)?
    
    @State private var decliningItem: SelectGroupRequestsModel.Item?
    
    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.s12) {
                // One group has nothing to choose from.
                if model.groups.count > 1 {
                    SelectChips(chips: chips, selection: $model.selectedGroupID, fill: .select.bgCard)
                }
                requests
                    .padding(.horizontal, Spacing.s16)
            }
            .padding(.top, Spacing.s8)
            .padding(.bottom, Spacing.s16)
        }
        .background(Color.select.bgGrouped)
        .selectPlainNavigationBar()
        .selectNavigationTitle(SL10n.screenSelectGroupRequestsTitle)
        .disabled(model.isWorking)
        .selectSheet(item: $decliningItem, background: .select.bgGrouped) { item in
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
    
    private var chips: [SelectChips<String?>.Chip] {
        [.init(value: nil, title: SL10n.screenSelectGroupRequestsAll)] + model.groups.map { .init(value: $0.id, title: $0.summary.name) }
    }
    
    @ViewBuilder
    private var requests: some View {
        let items = model.items
        if items.isEmpty {
            SelectEmptyState(icon: .userPlus, title: SL10n.screenSelectGroupManagementRequestsEmpty, message: SL10n.screenSelectGroupRequestsEmptyMessage)
                .selectCenteredInScreen()
        } else {
            LazyVStack(spacing: Spacing.s12) {
                ForEach(items) { item in
                    SelectJoinRequestCard(request: item.request,
                                          subtitle: item.group.summary.name,
                                          mediaProvider: mediaProvider,
                                          onOpenProfile: onOpenProfile.map { open in { open(item.request.id) } },
                                          onDecline: { decliningItem = item },
                                          onAccept: { Task { await model.accept(item) } })
                }
            }
        }
    }
}

/// A request: who asks, to which group and when, what they wrote, the answer.
struct SelectJoinRequestCard: View {
    let request: SelectGroupManagementModel.Request
    let subtitle: String
    let mediaProvider: MediaProviderProtocol?
    let onOpenProfile: (() -> Void)?
    let onDecline: () -> Void
    let onAccept: () -> Void
    
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s12) {
            if let onOpenProfile {
                Button(action: onOpenProfile) {
                    person
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint(SL10n.a11ySelectOpenProfile(request.name))
            } else {
                person
                    .accessibilityElement(children: .combine)
            }
            if let message = request.message {
                Text(message)
                    .font(.select.body)
                    .foregroundStyle(.select.textPrimary)
            }
            SelectButtonRow {
                Button(SL10n.actionSelectDecline, action: onDecline)
                    .buttonStyle(.select(.dangerSecondary, size: .compact, fillsWidth: true))
                    .accessibilityLabel(SL10n.a11ySelectDecline(request.name))
                Button(SL10n.actionSelectAccept, action: onAccept)
                    .buttonStyle(.select(size: .compact, fillsWidth: true))
                    .accessibilityLabel(SL10n.a11ySelectAccept(request.name))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s16)
        .selectCard()
    }
    
    private var person: some View {
        // The time goes under the group at the accessibility sizes.
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s4)) : AnyLayout(HStackLayout(alignment: .top, spacing: Spacing.s12))
        return HStack(spacing: Spacing.s12) {
            SelectRemoteImage(url: request.proxy.avatarURL, name: request.name, mediaProvider: mediaProvider, width: 44, height: 44)
            layout {
                VStack(alignment: .leading, spacing: 0) {
                    Text(request.name)
                        .font(.select.bodyEmphasis)
                        .foregroundStyle(.select.textPrimary)
                    Text(subtitle)
                        .font(.select.caption)
                        .foregroundStyle(.select.textSecondary)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                if let timestamp = request.proxy.formattedTimestamp {
                    Text(timestamp)
                        .font(.select.caption)
                        .foregroundStyle(.select.textSecondary)
                }
            }
        }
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
