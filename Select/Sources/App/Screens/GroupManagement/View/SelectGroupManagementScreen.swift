//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import PhotosUI
import SwiftUI

/// The admin's group screen (Figma «Управление группой» 1:1135): join requests and members, moderators, settings.
struct SelectGroupManagementScreen: View {
    enum Section: CaseIterable {
        case members
        case moderators
        case settings
    }
    
    @Bindable var model: SelectGroupManagementModel
    let cities: SelectCitiesModel
    let mediaProvider: MediaProviderProtocol?
    
    @State var section = Section.members
    @State private var query = ""
    @State private var decliningRequest: SelectGroupManagementModel.Request?
    @State private var removingMember: SelectGroupManagementModel.Member?
    @State private var isAssigning = false
    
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
                case .settings: SelectGroupSettingsForm(model: model, cities: cities, mediaProvider: mediaProvider)
                }
            }
            .padding(Spacing.s16)
        }
        .background(Color.select.bgSecondary.ignoresSafeArea())
        .selectPlainNavigationBar()
        .toolbar {
            SelectLeadingToolbarItem { header }
        }
        .selectBottomBar(isPresented: section != .members) { bottomButton }
        .disabled(model.isWorking)
        .task { await model.load() }
        .selectBottomSheet(item: $decliningRequest) { request in
            SelectDeclineRequestSheet(name: request.name) { reason in
                decliningRequest = nil
                Task { await model.decline(request, reason: reason) }
            } onCancel: {
                decliningRequest = nil
            }
        }
        .selectBottomSheet(item: $removingMember) { member in
            SelectRemoveMemberSheet(name: member.name) {
                removingMember = nil
                Task { await model.remove(member, reason: nil) }
            } onCancel: {
                removingMember = nil
            }
        }
        .selectBottomSheet(isPresented: $isAssigning) {
            SelectAssignModeratorSheet(candidates: model.candidates, mediaProvider: mediaProvider) { member in
                isAssigning = false
                Task { await model.assignModerator(member) }
            } onCancel: {
                isAssigning = false
            }
        }
        .alert(SL10n.screenSelectGroupManagementFailed, isPresented: hasFailed) {
            Button(SL10n.actionSelectDone) { }
        }
    }
    
    private var hasFailed: Binding<Bool> {
        Binding { model.hasFailed && !model.isWorking } set: { _ in model.dismissFailure() }
    }
    
    /// The main action of the moderators and the settings, pinned below the content.
    @ViewBuilder
    private var bottomButton: some View {
        switch section {
        case .members:
            EmptyView()
        case .moderators:
            Button(SL10n.actionSelectAssignModerator) { isAssigning = true }
                .buttonStyle(.select(fillsWidth: true))
                .accessibilityIdentifier(SelectA11yIdentifiers.assignModerator)
        case .settings:
            Button(SL10n.actionSelectSave) {
                Task { await model.saveSettings() }
            }
            .buttonStyle(.select(isLoading: model.isWorking, fillsWidth: true))
        }
    }
    
    /// The group in the bar: the cover, the name and the member count.
    private var header: some View {
        HStack(spacing: Spacing.s8) {
            SelectRemoteImage(url: model.coverURL, name: model.name, mediaProvider: mediaProvider, width: 40, height: 40, cornerRadius: Radius.avatarSmall)
            VStack(alignment: .leading, spacing: 0) {
                Text(model.name)
                    .font(.select.bodyEmphasis)
                    .foregroundStyle(.select.textPrimary)
                Text(SL10n.screenSelectGroupMembers(model.memberCount))
                    .font(.select.caption)
                    .foregroundStyle(.select.textSecondary)
            }
            .lineLimit(1)
            .frame(maxWidth: 220, alignment: .leading)
            // The bar offers its items no width of their own.
            .fixedSize()
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
    
    // MARK: - Members
    
    @ViewBuilder
    private var membersSection: some View {
        VStack(spacing: Spacing.s8) {
            HStack(spacing: Spacing.s8) {
                Text(SL10n.screenSelectGroupManagementRequests)
                    .font(.select.bodyEmphasis)
                    .foregroundStyle(.select.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if model.requests.isEmpty {
                    Text(verbatim: "0")
                        .font(.select.caption)
                        .foregroundStyle(.select.textSecondary)
                } else {
                    SelectCounter(count: model.requests.count)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            
            if model.requests.isEmpty {
                Text(SL10n.screenSelectGroupManagementRequestsEmpty)
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: 120)
                    .selectCard()
            } else {
                SelectCardRows(data: model.requests, id: \.id, row: requestRow)
            }
        }
        SelectSearchField(prompt: SL10n.screenSelectGroupManagementSearch, text: $query)
        SelectCardRows(data: model.members.filter(matching: query), id: \.id) { member in
            SelectGroupMemberRow(member: member, subtitle: role(of: member), mediaProvider: mediaProvider) {
                if !member.isAdmin {
                    SelectRowActionButton(title: SL10n.actionSelectRemove) { removingMember = member }
                }
            }
        }
    }
    
    private func requestRow(_ request: SelectGroupManagementModel.Request) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s12) {
            HStack(spacing: Spacing.s12) {
                SelectRemoteImage(url: request.proxy.avatarURL, name: request.name, mediaProvider: mediaProvider, width: 44, height: 44)
                VStack(alignment: .leading, spacing: 0) {
                    Text(request.name)
                        .font(.select.body)
                        .foregroundStyle(.select.textPrimary)
                    if let timestamp = request.proxy.formattedTimestamp {
                        Text(SL10n.screenSelectGroupManagementRequestTime(timestamp))
                            .font(.select.caption)
                            .foregroundStyle(.select.textSecondary)
                    }
                }
            }
            if let reason = request.proxy.reason, !reason.isEmpty {
                Text("«\(reason)»")
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textSecondary)
            }
            SelectButtonRow {
                Button(SL10n.actionSelectDecline) { decliningRequest = request }
                    .buttonStyle(.select(.secondary, size: .compact, fillsWidth: true))
                Button(SL10n.actionSelectAccept) {
                    Task { await model.accept(request) }
                }
                .buttonStyle(.select(size: .compact, fillsWidth: true))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s12)
    }
    
    private func role(of member: SelectGroupManagementModel.Member) -> String {
        if member.isAdmin {
            SL10n.commonRoleAdmin
        } else if member.isModerator {
            SL10n.commonRoleModerator
        } else {
            SL10n.commonRoleMember
        }
    }
    
    // MARK: - Moderators
    
    @ViewBuilder
    private var moderatorsSection: some View {
        HStack(spacing: Spacing.s8) {
            Text(SL10n.screenSelectGroupManagementModerators)
                .font(.select.titleSection)
                .foregroundStyle(.select.textPrimary)
            SelectCounter(count: model.moderators.count)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        if !model.moderators.isEmpty {
            SelectCardRows(data: model.moderators, id: \.id) { member in
                SelectGroupMemberRow(member: member, subtitle: SL10n.commonRoleModerator, mediaProvider: mediaProvider) {
                    SelectRowActionButton(title: SL10n.actionSelectRevoke) {
                        Task { await model.revokeModerator(member) }
                    }
                }
            }
        }
    }
}

/// A person of the group with an action on the right.
struct SelectGroupMemberRow<Trailing: View>: View {
    let member: SelectGroupManagementModel.Member
    let subtitle: String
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
                        .font(.select.body)
                        .foregroundStyle(.select.textPrimary)
                    Text(subtitle)
                        .font(.select.caption)
                        .foregroundStyle(.select.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            trailing
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s12)
    }
}

/// «Исключить», «Снять»: a dangerous text action at the end of a row.
private struct SelectRowActionButton: View {
    let title: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.select.bodySecondaryEmphasis)
                .foregroundStyle(.select.danger)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

extension [SelectGroupManagementModel.Member] {
    func filter(matching query: String) -> Self {
        let query = query.trimmingCharacters(in: .whitespaces)
        return query.isEmpty ? self : filter { $0.name.localizedStandardContains(query) }
    }
}

// MARK: - Settings

/// The group's cover, name, description and city (Figma «Настройки группы» 1:2710). The type can't change: the
/// backend only takes the city, the rest is the Matrix room's.
private struct SelectGroupSettingsForm: View {
    @Bindable var model: SelectGroupManagementModel
    let cities: SelectCitiesModel
    let mediaProvider: MediaProviderProtocol?
    
    @State private var photoItem: PhotosPickerItem?
    @State private var newCover: Image?
    @State private var isPickingCity = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s16) {
            field(SL10n.screenSelectCreateGroupCover) {
                cover
                PhotosPicker(SL10n.actionSelectReplaceCover, selection: $photoItem, matching: .images)
                    .buttonStyle(.select(.secondary, size: .compact, fillsWidth: true))
            }
            field(SL10n.screenSelectCreateGroupName) {
                SelectTextField(placeholder: SL10n.screenSelectCreateGroupNamePlaceholder, text: $model.name)
            }
            field(SL10n.screenSelectCreateGroupDescription) {
                SelectTextArea(placeholder: SL10n.screenSelectCreateGroupDescriptionPlaceholder, text: $model.topic)
            }
            field(SL10n.screenSelectCreateGroupCity) {
                Button { isPickingCity = true } label: {
                    HStack(spacing: Spacing.s8) {
                        Text(model.cityID.flatMap(cities.city) ?? SL10n.screenSelectCreateGroupCityNone)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        SelectIconView(.caretRight, size: 16)
                            .foregroundStyle(.select.textSecondary)
                    }
                    .selectInputField(isFocused: false, hasError: false)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(Spacing.s16)
        .selectCard()
        .sheet(isPresented: $isPickingCity) {
            SelectCityPickerSheet(model: cities)
        }
        .onChange(of: cities.selectedCityID) { _, cityID in
            if let cityID {
                model.cityID = cityID
            }
        }
        .onChange(of: photoItem) { _, item in
            Task {
                guard let data = try? await item?.loadTransferable(type: Data.self), UIImage(data: data) != nil else { return }
                model.coverData = data
                showNewCover()
            }
        }
        // Back from another section: the picked cover waits in the model.
        .onAppear(perform: showNewCover)
        .task { await cities.load() }
    }
    
    @ViewBuilder
    private var cover: some View {
        if let newCover {
            Color.select.bgSecondary
                .overlay { newCover.resizable().scaledToFill().allowsHitTesting(false) }
                .frame(height: 144)
                .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                .accessibilityHidden(true)
        } else {
            SelectRemoteImage(url: model.coverURL, name: model.name, mediaProvider: mediaProvider, width: nil, height: 144, cornerRadius: Radius.card)
        }
    }
    
    private func showNewCover() {
        newCover = model.coverData.flatMap(UIImage.init(data:)).map(Image.init(uiImage:))
    }
    
    private func field(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s8) {
            Text(title)
                .font(.select.bodySecondaryEmphasis)
                .foregroundStyle(.select.textPrimary)
            content()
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
                SelectGroupManagementScreen(model: model, cities: cities, mediaProvider: original.context.mediaProvider)
            } else {
                ProgressView()
            }
        }
        .task {
            let roomID = original.context.viewState.details.id
            guard let context = runtime.sessionContext, let room = await context.groupRooms?.room(roomID) else { return }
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
            .previewLayout(.fixed(width: 402, height: 1070))
            .previewDisplayName("Settings")
    }
    
    static func screen(_ section: SelectGroupManagementScreen.Section, hasRequests: Bool = true) -> some View {
        // No description, as in the Figma settings.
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
    
    /// The fixture's room with the 214 members of the Figma header, which counts the loaded ones.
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
