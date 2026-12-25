//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import PhotosUI
import SwiftUI

/// The admin's group screen: join requests and members, moderators, settings.
struct SelectGroupManagementScreen: View {
    enum Section: CaseIterable {
        case members
        case moderators
        case settings
    }
    
    @Bindable var model: SelectGroupManagementModel
    let cities: SelectCitiesModel
    let mediaProvider: MediaProviderProtocol?
    /// Opens the profile of someone who asks to join.
    var onOpenProfile: ((String) -> Void)?
    
    @State var section = Section.members
    @State private var query = ""
    @State private var decliningRequest: SelectGroupManagementModel.Request?
    @State private var removingMember: SelectGroupManagementModel.Member?
    /// Apart from the member, whose name stays in the alert while it closes.
    @State private var isRemoving = false
    @State private var isAssigning = false
    /// The picked cover while it loads, also under another section.
    @State private var coverItem: PhotosPickerItem?
    @State private var hasCoverFailed = false
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s16) {
                SelectSegmentedControl(segments: [.init(value: Section.members, title: SL10n.screenSelectGroupManagementMembers),
                                                  .init(value: .moderators, title: SL10n.screenSelectGroupManagementModerators),
                                                  .init(value: .settings, title: SL10n.screenSelectGroupManagementSettings)],
                                       selection: $section)
                
                switch section {
                case .members: membersSection
                case .moderators: moderatorsSection
                case .settings: SelectGroupSettingsForm(model: model, cities: cities, mediaProvider: mediaProvider, photoItem: $coverItem)
                }
            }
            .padding(Spacing.s16)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.select.bgGrouped)
        .selectPlainNavigationBar()
        .toolbar {
            ToolbarItem(placement: .principal) { header }
        }
        .selectBottomBar(isPresented: section == .settings) {
            Button(SL10n.actionSelectSave) {
                Task { await model.saveSettings() }
            }
            .buttonStyle(.select(isLoading: model.isWorking, fillsWidth: true))
            .disabled(coverItem != nil)
        }
        .disabled(model.isWorking)
        .task { await model.load() }
        // Another pick cancels the load of the previous one.
        .task(id: coverItem) {
            guard let coverItem else { return }
            let data = try? await coverItem.loadTransferable(type: Data.self)
            guard !Task.isCancelled else { return }
            if let data, UIImage(data: data) != nil {
                model.coverData = data
            } else {
                hasCoverFailed = true
            }
            self.coverItem = nil
        }
        .selectSheet(item: $decliningRequest, background: .select.bgGrouped) { request in
            SelectDeclineRequestSheet(name: request.name) { reason in
                decliningRequest = nil
                Task { await model.decline(request, reason: reason) }
            } onCancel: {
                decliningRequest = nil
            }
        }
        .selectConfirmation(SL10n.screenSelectGroupManagementRemoveTitle,
                            isPresented: $isRemoving,
                            message: SL10n.screenSelectGroupManagementRemoveMessage(removingMember?.name ?? ""),
                            actionTitle: SL10n.actionSelectRemove) {
            guard let removingMember else { return }
            Task { await model.remove(removingMember, reason: nil) }
        }
        .selectSheet(isPresented: $isAssigning, background: .select.bgGrouped) {
            SelectAssignModeratorSheet(candidates: model.candidates, mediaProvider: mediaProvider) { member in
                isAssigning = false
                Task { await model.assignModerator(member) }
            }
        }
        .alert(SL10n.screenSelectGroupManagementFailed, isPresented: hasFailed) {
            Button(SL10n.actionSelectDone) { }
        }
        .alert(SL10n.commonSelectErrorPhoto, isPresented: $hasCoverFailed) {
            Button(SL10n.actionSelectDone) { }
        }
    }
    
    private var hasFailed: Binding<Bool> {
        Binding { model.hasFailed && !model.isWorking } set: { _ in model.dismissFailure() }
    }
    
    /// The group in the bar: the cover, the name and the member count.
    private var header: some View {
        HStack(spacing: Spacing.s8) {
            SelectRemoteImage(url: model.coverURL, name: model.name, mediaProvider: mediaProvider, width: 36, height: 36)
            VStack(alignment: .leading, spacing: 0) {
                Text(model.name)
                    .font(.select.bodySecondaryEmphasis)
                    .foregroundStyle(.select.textPrimary)
                Text(SL10n.screenSelectGroupMembers(model.memberCount))
                    .font(.select.time)
                    .foregroundStyle(.select.textSecondary)
            }
            .lineLimit(1)
            .frame(maxWidth: 180, alignment: .leading)
            // The bar offers its items no width of their own.
            .fixedSize()
        }
        // The bar doesn't grow with the text.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .padding(.leading, Spacing.s4)
        .padding(.trailing, Spacing.s16)
        .frame(height: 44)
        .selectGlass()
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
    
    // MARK: - Members
    
    @ViewBuilder
    private var membersSection: some View {
        if !model.requests.isEmpty {
            VStack(spacing: Spacing.s8) {
                SelectSectionHeader(title: SL10n.screenSelectGroupManagementRequestsCount(model.requests.count))
                LazyVStack(spacing: Spacing.s12) {
                    ForEach(model.requests, content: requestCard)
                }
            }
            SelectSectionHeader(title: SL10n.screenSelectGroupManagementMembers)
                .padding(.bottom, -Spacing.s8)
        }
        SelectSearchField(prompt: SL10n.screenSelectGroupManagementSearch, text: $query, fill: .select.bgCard)
        SelectCardRows(data: model.members.filter(matching: query), id: \.id, isLazy: true, dividerInset: Spacing.s16 + 44 + Spacing.s12) { member in
            SelectGroupMemberRow(member: member, mediaProvider: mediaProvider) {
                HStack(spacing: Spacing.s4) {
                    if member.isAdmin {
                        SelectRoleBadge(role: .admin)
                    } else {
                        if member.isModerator {
                            SelectRoleBadge(role: .moderator)
                        }
                        menu(for: member)
                    }
                }
            }
        }
        if model.requests.isEmpty {
            Text(SL10n.screenSelectGroupManagementNoRequests)
                .font(.select.caption)
                .foregroundStyle(.select.textSecondary)
                .padding(.horizontal, Spacing.s16)
        }
    }
    
    private func requestCard(_ request: SelectGroupManagementModel.Request) -> some View {
        SelectJoinRequestCard(request: request,
                              subtitle: SL10n.screenSelectGroupManagementRequest,
                              mediaProvider: mediaProvider,
                              onOpenProfile: onOpenProfile.map { open in { open(request.id) } },
                              onDecline: { decliningRequest = request },
                              onAccept: { Task { await model.accept(request) } })
    }
    
    private func menu(for member: SelectGroupManagementModel.Member) -> some View {
        SelectMoreMenu(name: member.name) {
            if member.isModerator {
                Button(SL10n.actionSelectRevoke) {
                    Task { await model.revokeModerator(member) }
                }
            }
            Button(SL10n.actionSelectRemove, role: .destructive) {
                removingMember = member
                isRemoving = true
            }
        }
    }
    
    // MARK: - Moderators
    
    private var moderatorsSection: some View {
        VStack(spacing: 0) {
            ForEach(model.moderators) { member in
                SelectGroupMemberRow(member: member, mediaProvider: mediaProvider) { menu(for: member) }
                SelectDivider()
                    .padding(.leading, Spacing.s16 + 44 + Spacing.s12)
            }
            SelectListRow(title: SL10n.actionSelectAssignModerator, style: .accent) { isAssigning = true }
                .accessibilityIdentifier(SelectA11yIdentifiers.assignModerator)
        }
        .selectCard()
    }
}

/// A person of the group with an action on the right.
struct SelectGroupMemberRow<Trailing: View>: View {
    let member: SelectGroupManagementModel.Member
    var subtitle: String?
    let mediaProvider: MediaProviderProtocol?
    @ViewBuilder let trailing: Trailing
    
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    var body: some View {
        // The action goes under the name at the accessibility sizes.
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s8)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
        layout {
            HStack(spacing: Spacing.s12) {
                SelectRemoteImage(url: member.avatarURL, name: member.name, mediaProvider: mediaProvider, width: 44, height: 44)
                VStack(alignment: .leading, spacing: 0) {
                    Text(member.name)
                        .font(.select.bodyMedium)
                        .foregroundStyle(.select.textPrimary)
                    if let subtitle {
                        Text(subtitle)
                            .font(.select.caption)
                            .foregroundStyle(.select.textSecondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            trailing
                .fixedSize(horizontal: !dynamicTypeSize.isAccessibilitySize, vertical: false)
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s8)
    }
}

/// «•••» at the end of a row or a card, with the actions that are too easy to tap by accident.
struct SelectMoreMenu<Items: View>: View {
    /// Whom the actions are for.
    let name: String
    @ViewBuilder let items: Items
    
    var body: some View {
        Menu {
            items
        } label: {
            SelectIconView(.dotsThreeBold)
                .foregroundStyle(.select.textSecondary)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(SL10n.a11ySelectPersonActions(name))
        // The space around the dots is a part of their 44 pt.
        .padding(.trailing, -Spacing.s10)
    }
}

extension [SelectGroupManagementModel.Member] {
    func filter(matching query: String) -> Self {
        let query = query.trimmingCharacters(in: .whitespaces)
        return query.isEmpty ? self : filter { $0.name.localizedStandardContains(query) }
    }
}

// MARK: - Settings

/// The group's cover, name, city and description. The type can't change: the backend only takes the city, the rest is
/// the Matrix room's.
private struct SelectGroupSettingsForm: View {
    @Bindable var model: SelectGroupManagementModel
    let cities: SelectCitiesModel
    let mediaProvider: MediaProviderProtocol?
    
    @Binding var photoItem: PhotosPickerItem?
    @State private var newCover: Image?
    @State private var isPickingCity = false
    
    var body: some View {
        VStack(spacing: Spacing.s20) {
            PhotosPicker(selection: $photoItem, matching: .images) {
                VStack(spacing: Spacing.s8) {
                    cover
                        .overlay {
                            if photoItem != nil {
                                ProgressView()
                            }
                        }
                    Text(SL10n.actionSelectReplaceCover)
                        .font(.select.bodySecondaryEmphasis)
                        .foregroundStyle(.select.accent)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity)
            
            VStack(spacing: 0) {
                SelectFormField(title: SL10n.screenSelectCreateGroupName, placeholder: SL10n.screenSelectCreateGroupNamePlaceholder, text: $model.name)
                SelectDivider()
                    .padding(.leading, Spacing.s16)
                SelectListRow(title: SL10n.screenSelectCreateGroupCity,
                              accessory: .detail(model.cityID.flatMap(cities.cityName) ?? SL10n.screenSelectCreateGroupCityNone)) {
                    isPickingCity = true
                }
                SelectFormField(title: SL10n.screenSelectCreateGroupDescription,
                                placeholder: SL10n.screenSelectCreateGroupDescriptionPlaceholder,
                                text: $model.topic,
                                isLongText: true)
            }
            .selectCard()
        }
        .selectSheet(isPresented: $isPickingCity, height: SelectCityPickerSheet.height, background: .select.bgGrouped) {
            SelectCityPickerSheet(model: cities)
        }
        .onChange(of: cities.selectedCityID) { _, cityID in
            if let cityID {
                model.cityID = cityID
            }
        }
        // Also back from another section: the picked cover waits in the model.
        .onChange(of: model.coverData, initial: true) { _, coverData in
            // Once saved it stays until the room has it.
            if let image = coverData.flatMap(UIImage.init(data:)) {
                newCover = Image(uiImage: image)
            }
        }
        .task { await cities.load() }
    }
    
    @ViewBuilder
    private var cover: some View {
        if let newCover {
            newCover
                .resizable()
                .scaledToFill()
                .frame(width: 104, height: 104)
                .clipShape(SelectAvatar.shape(side: 104, isGroup: true))
                .accessibilityHidden(true)
        } else {
            SelectRemoteImage(url: model.coverURL, name: model.name, mediaProvider: mediaProvider, width: 104, height: 104, isGroup: true)
        }
    }
}

/// Loads the group's room, then shows its management; the upstream details while it loads or if it can't.
struct SelectGroupManagementLoader: View {
    let original: RoomDetailsScreen
    let runtime: SelectRuntime
    @State private var model: SelectGroupManagementModel?
    @State private var cities: SelectCitiesModel?
    
    var body: some View {
        Group {
            if let model, let cities {
                SelectGroupManagementScreen(model: model, cities: cities, mediaProvider: original.context.mediaProvider) { userID in
                    runtime.openRoute?(.roomMemberDetails(userID: userID))
                }
            } else {
                ProgressView()
            }
        }
        .task {
            let roomID = original.context.viewState.details.id
            // Back from another screen the model is there, with its requests and unsaved settings.
            guard model == nil, let context = runtime.sessionContext, let room = await context.groupRooms?.room(roomID) else { return }
            cities = SelectCitiesModel(apiClient: context.apiClient, userID: context.userID, persistsSelection: false)
            model = SelectGroupManagementModel(roomProxy: room, ownUserID: context.userID, apiClient: context.apiClient,
                                               group: runtime.knownGroups[roomID], groupRooms: context.groupRooms)
        }
    }
}

// MARK: - Previews

struct SelectGroupManagementScreen_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        screen(.members)
            .previewDisplayName("Requests")
        screen(.members, hasRequests: false)
            .previewDisplayName("No requests")
        screen(.moderators)
            .previewDisplayName("Moderators")
        screen(.settings)
            .previewDisplayName("Settings")
    }
    
    static func screen(_ section: SelectGroupManagementScreen.Section, hasRequests: Bool = true) -> some View {
        // No description: the settings show the placeholder.
        let group = SelectGroupSummary(groupID: "closed", roomID: "!closed:select.test", kind: .closed, name: "Ужины в центре", cityID: "moscow",
                                       memberCount: 214, myStatus: .joined)
        let model = SelectGroupManagementModel(roomProxy: room(hasRequests: hasRequests), ownUserID: "@alice:select.test",
                                               apiClient: nil, group: group, groupRooms: nil)
        return NavigationStack {
            SelectGroupManagementScreen(model: model,
                                        cities: SelectGroupFixtures.citiesModel(apiClient: SelectAPIClientMock(.existingUser)),
                                        mediaProvider: MediaProviderMock(.init()),
                                        section: section)
        }
    }
    
    /// The fixture's room with 214 members: the header counts the loaded ones.
    static func room(hasRequests: Bool) -> JoinedRoomProxyMock {
        let fixture = SelectGroupFixtures.managedRoom(hasRequests: hasRequests)
        let members = fixture.membersPublisher.value.compactMap { $0 as? RoomMemberProxyMock }
        let others = (members.count..<214).map { index in
            RoomMemberProxyMock(with: .init(userID: "@member\(index):select.test",
                                            displayName: index == members.count ? "Татьяна Аксёнова" : "Юлия Миронова",
                                            membership: .join))
        }
        return JoinedRoomProxyMock(.init(id: fixture.id, name: "Ужины в центре", avatarURL: .mockMXCAvatar, members: members + others,
                                         knockRequestsState: fixture.knockRequestsStatePublisher.value, ownUserID: fixture.ownUserID))
    }
}
