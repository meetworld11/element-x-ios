//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import PhotosUI
import SwiftUI

/// The admin's group screen (Figma «Управление группой»): join requests and members, moderators, settings.
struct SelectGroupManagementScreen: View {
    enum Section: CaseIterable {
        case members
        case moderators
        case settings
    }
    
    @Bindable var model: SelectGroupManagementModel
    let cities: SelectCitiesModel
    let mediaProvider: MediaProviderProtocol?
    
    @State private var section = Section.members
    @State private var query = ""
    @State private var decliningRequest: SelectGroupManagementModel.Request?
    @State private var declineReason = ""
    @State private var removingMember: SelectGroupManagementModel.Member?
    @State private var isAssigning = false
    @State private var photoItem: PhotosPickerItem?
    @State private var isPickingCity = false
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s16) {
                Picker(SL10n.screenSelectGroupManagementTitle, selection: $section) {
                    Text(SL10n.screenSelectGroupManagementMembers).tag(Section.members)
                    Text(SL10n.screenSelectGroupManagementModerators).tag(Section.moderators)
                    Text(SL10n.screenSelectGroupManagementSettings).tag(Section.settings)
                }
                .pickerStyle(.segmented)
                
                switch section {
                case .members: membersSection
                case .moderators: moderatorsSection
                case .settings: settingsSection
                }
            }
            .padding(Spacing.s16)
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .navigationTitle(model.name)
        .navigationBarTitleDisplayMode(.inline)
        .disabled(model.isWorking)
        .task { await model.load() }
        .alert(SL10n.screenSelectGroupManagementDeclineTitle, isPresented: isDeclining) {
            TextField(SL10n.screenSelectGroupManagementDeclineReason, text: $declineReason)
            Button(SL10n.actionSelectCancel, role: .cancel) { decliningRequest = nil }
            Button(SL10n.actionSelectDecline, role: .destructive) {
                guard let request = decliningRequest else { return }
                decliningRequest = nil
                Task { await model.decline(request, reason: declineReason) }
            }
        }
        .alert(SL10n.screenSelectGroupManagementRemoveTitle(removingMember?.name ?? ""), isPresented: isRemoving) {
            Button(SL10n.actionSelectCancel, role: .cancel) { removingMember = nil }
            Button(SL10n.actionSelectRemove, role: .destructive) {
                guard let member = removingMember else { return }
                removingMember = nil
                Task { await model.remove(member, reason: nil) }
            }
        } message: {
            Text(SL10n.screenSelectGroupManagementRemoveMessage)
        }
        .alert(SL10n.screenSelectGroupManagementFailed, isPresented: .constant(model.hasFailed && !model.isWorking)) {
            Button(SL10n.actionSelectDone) { }
        }
        .sheet(isPresented: $isAssigning) {
            assignSheet
        }
        .sheet(isPresented: $isPickingCity) {
            SelectCityPickerSheet(model: cities)
        }
        .onChange(of: cities.selectedCityID) { _, cityID in
            if let cityID {
                model.cityID = cityID
            }
        }
    }
    
    // MARK: - Members
    
    @ViewBuilder
    private var membersSection: some View {
        if !model.requests.isEmpty {
            header(SL10n.screenSelectGroupManagementRequests, count: model.requests.count)
            VStack(spacing: 0) {
                ForEach(model.requests, content: requestRow)
            }
            .card()
        }
        SelectSearchField(prompt: SL10n.screenSelectGroupManagementSearch, text: $query)
        VStack(spacing: 0) {
            ForEach(filtered(model.members)) { member in
                memberRow(member, subtitle: role(of: member)) {
                    if !member.isAdmin {
                        Button(SL10n.actionSelectRemove) { removingMember = member }
                            .font(.select.bodySecondaryEmphasis)
                            .foregroundStyle(.select.danger)
                    }
                }
            }
        }
        .card()
    }
    
    private func requestRow(_ request: SelectGroupManagementModel.Request) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s8) {
            HStack(spacing: Spacing.s12) {
                avatar(url: request.proxy.avatarURL, name: request.proxy.displayName ?? request.proxy.userID, id: request.proxy.userID)
                VStack(alignment: .leading, spacing: Spacing.s4 / 2) {
                    Text(request.proxy.displayName ?? request.proxy.userID)
                        .font(.select.bodyEmphasis)
                    if let timestamp = request.proxy.formattedTimestamp {
                        Text(timestamp)
                            .font(.select.caption)
                            .foregroundStyle(.select.textSecondary)
                    }
                }
            }
            if let reason = request.proxy.reason, !reason.isEmpty {
                Text("«\(reason)»")
                    .font(.select.bodySecondary)
            }
            HStack(spacing: Spacing.s8) {
                Button(SL10n.actionSelectDecline) {
                    declineReason = ""
                    decliningRequest = request
                }
                .buttonStyle(.select(.secondary, fillsWidth: true))
                Button(SL10n.actionSelectAccept) {
                    Task { await model.accept(request) }
                }
                .buttonStyle(.select(fillsWidth: true))
            }
        }
        .padding(Spacing.s16)
    }
    
    // MARK: - Moderators
    
    @ViewBuilder
    private var moderatorsSection: some View {
        header(SL10n.screenSelectGroupManagementModerators, count: model.moderators.count)
        if !model.moderators.isEmpty {
            VStack(spacing: 0) {
                ForEach(model.moderators) { member in
                    memberRow(member, subtitle: SL10n.commonRoleModerator) {
                        Button(SL10n.actionSelectRevoke) {
                            Task { await model.revokeModerator(member) }
                        }
                        .font(.select.bodySecondaryEmphasis)
                        .foregroundStyle(.select.danger)
                    }
                }
            }
            .card()
        }
        Button(SL10n.actionSelectAssignModerator) { isAssigning = true }
            .buttonStyle(.select(.secondary, fillsWidth: true))
            .accessibilityIdentifier(SelectA11yIdentifiers.assignModerator)
    }
    
    private var assignSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.s12) {
                    SelectSearchField(prompt: SL10n.screenSelectGroupManagementSearch, text: $query)
                    VStack(spacing: 0) {
                        ForEach(filtered(model.candidates)) { member in
                            memberRow(member, subtitle: SL10n.commonRoleMember) {
                                Button(SL10n.actionSelectAssign) {
                                    isAssigning = false
                                    Task { await model.assignModerator(member) }
                                }
                                .buttonStyle(.select(.primary))
                            }
                        }
                    }
                    .card()
                }
                .padding(Spacing.s16)
            }
            .background(Color.select.bgScreen.ignoresSafeArea())
            .navigationTitle(SL10n.screenSelectGroupManagementAssignTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(SL10n.actionSelectCancel) { isAssigning = false }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
    
    // MARK: - Settings
    
    private var settingsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.s12) {
            Text(SL10n.screenSelectCreateGroupCover)
                .font(.select.bodyEmphasis)
            PhotosPicker(SL10n.actionSelectReplaceCover, selection: $photoItem, matching: .images)
                .buttonStyle(.select(.secondary, fillsWidth: true))
                .onChange(of: photoItem) { _, item in
                    Task { model.coverData = try? await item?.loadTransferable(type: Data.self) }
                }
            Text(SL10n.screenSelectCreateGroupName)
                .font(.select.bodyEmphasis)
            TextField(SL10n.screenSelectCreateGroupNamePlaceholder, text: $model.name)
                .padding(Spacing.s12)
                .background(.select.bgInput, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            Text(SL10n.screenSelectCreateGroupDescription)
                .font(.select.bodyEmphasis)
            TextField(SL10n.screenSelectCreateGroupDescriptionPlaceholder, text: $model.topic, axis: .vertical)
                .lineLimit(2...5)
                .padding(Spacing.s12)
                .background(.select.bgInput, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            Button { isPickingCity = true } label: {
                HStack(spacing: Spacing.s8) {
                    Text(SL10n.screenSelectCreateGroupCity)
                        .foregroundStyle(.select.textPrimary)
                    Spacer()
                    Text(model.cityID.flatMap(cities.city) ?? SL10n.screenSelectCreateGroupCityNone)
                        .foregroundStyle(.select.textSecondary)
                    SelectIconView(.caretRight, size: 16)
                        .foregroundStyle(.select.textSecondary)
                }
                .padding(Spacing.s12)
                .background(.select.bgInput, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            }
            .buttonStyle(.plain)
            Button(SL10n.actionSelectSave) {
                Task { await model.saveSettings() }
            }
            .buttonStyle(.select(isLoading: model.isWorking, fillsWidth: true))
            .padding(.top, Spacing.s8)
        }
        .task { await cities.load() }
    }
    
    // MARK: - Rows
    
    private func memberRow(_ member: SelectGroupManagementModel.Member, subtitle: String, @ViewBuilder trailing: () -> some View) -> some View {
        HStack(spacing: Spacing.s12) {
            avatar(url: member.avatarURL, name: member.name, id: member.id)
            VStack(alignment: .leading, spacing: Spacing.s4 / 2) {
                Text(member.name)
                    .font(.select.body)
                    .foregroundStyle(.select.textPrimary)
                Text(subtitle)
                    .font(.select.caption)
                    .foregroundStyle(.select.textSecondary)
            }
            Spacer(minLength: Spacing.s8)
            trailing()
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s12)
    }
    
    private func avatar(url: URL?, name: String, id: String) -> some View {
        LoadableAvatarImage(url: url, name: name, contentID: id, avatarSize: .user(on: .roomMembersList), mediaProvider: mediaProvider)
            .accessibilityHidden(true)
    }
    
    private func header(_ title: String, count: Int) -> some View {
        HStack(spacing: Spacing.s8) {
            Text(title)
                .font(.select.titleSection)
            SelectCounter(count: count)
        }
        .accessibilityElement(children: .combine)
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
    
    private func filtered(_ members: [SelectGroupManagementModel.Member]) -> [SelectGroupManagementModel.Member] {
        let query = query.trimmingCharacters(in: .whitespaces)
        return query.isEmpty ? members : members.filter { $0.name.localizedStandardContains(query) }
    }
    
    private var isDeclining: Binding<Bool> {
        Binding { decliningRequest != nil } set: {
            if !$0 {
                decliningRequest = nil
            }
        }
    }
    
    private var isRemoving: Binding<Bool> {
        Binding { removingMember != nil } set: {
            if !$0 {
                removingMember = nil
            }
        }
    }
}

private extension View {
    func card() -> some View {
        background(.select.bgCard, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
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
