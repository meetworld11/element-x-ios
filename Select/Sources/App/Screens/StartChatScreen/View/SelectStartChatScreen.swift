//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Replaces the upstream `StartChatScreen` with «Новый чат»; opening or creating the DM stays upstream.
struct SelectStartChatScreen: View {
    @ObservedObject var context: StartChatScreenViewModel.Context
    @State var model: SelectStartChatModel
    @Environment(\.openURL) private var openURL
    /// A sheet, unlike a whole screen, starts right at its edge.
    @State private var isInSheet = false
    /// Until the chat opens or fails to: a second tap would create a second chat.
    @State private var isOpeningChat = false
    
    var body: some View {
        // The rows are as wide as the screen, for the lines between them.
        ScrollView {
            content
                .padding(.bottom, Spacing.s16)
                .selectAnimation(model.contactsState)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .selectTopBar(background: .select.bgScreen) {
            SelectNavigationBar(style: .title(SL10n.actionSelectNewChat,
                                              action: .init(icon: .x, label: SL10n.actionSelectCancel) {
                                                  context.send(viewAction: .close)
                                              }))
                                              .padding(.top, isInSheet ? Spacing.s16 : 0)
            SelectSearchField(prompt: SL10n.screenSelectNewChatSearch, text: $model.query)
                .accessibilityIdentifier(SelectA11yIdentifiers.newChatSearch)
                .padding(.horizontal, Spacing.s16)
        }
        .background(Color.select.bgScreen)
        .onGeometryChange(for: Bool.self) { $0.safeAreaInsets.top == 0 } action: { isInSheet = $0 }
        .navigationTitle(SL10n.actionSelectNewChat)
        // A large title of the hidden bar would still take part in the scroll and jerk its return.
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .navigationBar)
        .alert(item: $context.alertInfo)
        // There's no chat with the person yet: upstream asks to confirm an invite here, «Написать» just opens the chat.
        .onChange(of: context.selectedUserToInvite?.user) { _, user in
            guard let user else { return }
            context.selectedUserToInvite = nil
            context.send(viewAction: .createDM(user: user))
        }
        .onChange(of: context.alertInfo?.id) { _, alertID in
            if alertID != nil {
                isOpeningChat = false
            }
        }
        .task { await model.load() }
    }
    
    @ViewBuilder
    private var content: some View {
        switch model.contactsState {
        case .denied:
            accessDenied
        case _ where !model.query.isEmpty:
            searchResults
        case .notRequested:
            accessRequest
        case .syncing:
            syncing
        case .loaded:
            contactsList
        }
    }
    
    private var accessRequest: some View {
        VStack(spacing: Spacing.s24) {
            SelectEmptyState(icon: .addressBook,
                             title: SL10n.screenSelectNewChatAccessTitle,
                             message: SL10n.screenSelectNewChatAccessMessage,
                             verticalPadding: 0)
            Button(SL10n.actionSelectAllowAccess) {
                Task { await model.requestAccess() }
            }
            .buttonStyle(.select(size: .medium))
            .accessibilityIdentifier(SelectA11yIdentifiers.newChatAllowContacts)
        }
        .padding(Spacing.s16)
        .selectCenteredInScreen(heightShare: 0.81)
    }
    
    /// The search by nick works without the access.
    private var accessDenied: some View {
        VStack(spacing: 0) {
            SelectWarningBanner(text: SL10n.screenSelectNewChatContactsDenied,
                                style: .card(icon: .addressBook),
                                action: .init(title: SL10n.actionOpen) {
                                    if let url = URL(string: UIApplication.openSettingsURLString) {
                                        openURL(url)
                                    }
                                })
                                .padding([.horizontal, .top], Spacing.s16)
            if !model.query.isEmpty {
                searchResults
            }
        }
    }
    
    private var syncing: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Spacing.s8) {
                ProgressView()
                    .controlSize(.small)
                    .tint(.select.accent)
                SelectSectionHeader(title: SL10n.screenSelectNewChatSyncing, leadingPadding: 0)
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.top, Spacing.s20)
            .padding(.bottom, Spacing.s2)
            ForEach(Self.skeletonWidths, id: \.self) { SkeletonRow(nameWidth: $0) }
        }
    }
    
    /// The grey bars in place of the names.
    private static let skeletonWidths: [CGFloat] = [150, 190, 130, 170, 140, 180]
    
    private var contactsList: some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            if model.contactsOnSelect.isEmpty, model.contactsNotOnSelect.isEmpty {
                Text(SL10n.screenSelectNewChatNoContacts)
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textSecondary)
                    .padding(.horizontal, Spacing.s16)
                    .padding(.top, Spacing.s24)
            }
            if !model.contactsOnSelect.isEmpty {
                sectionHeader(SL10n.screenSelectNewChatOnSelect)
                ForEach(model.contactsOnSelect) { person in
                    contactRow(person)
                }
            }
            if !model.contactsNotOnSelect.isEmpty {
                sectionHeader(SL10n.screenSelectNewChatNotOnSelect)
                ForEach(model.contactsNotOnSelect) { contact in
                    inviteRow(contact)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(SelectA11yIdentifiers.newChatContacts)
    }
    
    private func sectionHeader(_ title: String) -> some View {
        SelectSectionHeader(title: title)
            .padding(.top, Spacing.s20)
            .padding(.bottom, Spacing.s2)
    }
    
    private func contactRow(_ person: SelectStartChatPerson) -> some View {
        writeButton(to: person, name: person.name, subtitle: model.contactNicks[person.userID].map { "@\($0)" })
            .task { await model.loadDetails(of: person) }
    }
    
    private func inviteRow(_ contact: SelectDeviceContact) -> some View {
        PersonRow(name: contact.name) {
            SelectAvatar(name: contact.name, size: .list)
        } action: {
            ShareLink(item: SL10n.screenSelectNewChatInviteText) {
                Text(SL10n.actionSelectInvite)
            }
            .buttonStyle(.select(.secondary, size: .capsule))
            .accessibilityLabel(SL10n.a11ySelectInvite(contact.name))
        }
    }
    
    @ViewBuilder
    private var searchResults: some View {
        if !model.searchResults.isEmpty {
            LazyVStack(alignment: .leading, spacing: 0) {
                sectionHeader(SL10n.screenSelectNewChatFoundByNick)
                ForEach(model.searchResults) { person in
                    foundRow(person)
                }
            }
        } else if model.isSearching {
            ProgressView()
                .tint(.select.accent)
                .frame(maxWidth: .infinity)
                .padding(.top, Spacing.s32)
        } else {
            let emptyState = SelectEmptyState(icon: .magnifyingGlass,
                                              title: SL10n.screenSelectNewChatNothingFound,
                                              message: SL10n.screenSelectNewChatNothingFoundMessage,
                                              tone: .neutral,
                                              verticalPadding: Spacing.s32)
                .padding(.horizontal, Spacing.s16)
            if model.contactsState == .denied {
                emptyState
            } else {
                emptyState.selectCenteredInScreen(heightShare: 0.81)
            }
        }
    }
    
    @ViewBuilder
    private func foundRow(_ person: SelectStartChatPerson) -> some View {
        let name = model.name(of: person)
        if person.canMessage {
            writeButton(to: person, name: name, subtitle: SL10n.screenSelectNewChatOnSelect)
        } else {
            personRow(person, name: name, subtitle: SL10n.screenSelectNewChatRestricted)
                .accessibilityElement(children: .combine)
        }
    }
    
    /// The whole row opens the chat.
    private func writeButton(to person: SelectStartChatPerson, name: String, subtitle: String?) -> some View {
        Button { write(to: person) } label: {
            personRow(person, name: name, subtitle: subtitle)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(SL10n.a11ySelectWrite(name))
        .accessibilityValue(subtitle ?? "")
        .accessibilityIdentifier(SelectA11yIdentifiers.newChatWrite(person.userID))
    }
    
    private func personRow(_ person: SelectStartChatPerson, name: String, subtitle: String?) -> some View {
        PersonRow(name: name, subtitle: subtitle) {
            SelectRemoteImage(url: model.avatarURL(of: person),
                              // The initials leave out the «@» of a nick.
                              name: name.hasPrefix("@") ? String(name.dropFirst()) : name,
                              mediaProvider: context.mediaProvider,
                              width: 44, height: 44)
        } action: {
            EmptyView()
        }
    }
    
    private func write(to person: SelectStartChatPerson) {
        guard !isOpeningChat else { return }
        isOpeningChat = true
        context.send(viewAction: .selectUser(UserProfile(userID: person.userID, displayName: model.name(of: person))))
    }
}

/// Someone in the list with an optional action at the end, below the name at the accessibility sizes.
private struct PersonRow<Avatar: View, Action: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let name: String
    var subtitle: String?
    @ViewBuilder let avatar: Avatar
    @ViewBuilder let action: Action
    
    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s12)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
        PersonRowLayout {
            avatar
        } content: {
            layout {
                VStack(alignment: .leading, spacing: 0) {
                    Text(name)
                        .font(.select.bodyEmphasis)
                        .foregroundStyle(.select.textPrimary)
                    if let subtitle {
                        Text(subtitle)
                            .font(.select.caption)
                            .foregroundStyle(.select.textSecondary)
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                action
            }
        }
    }
}

/// The avatar and what's beside it, with a line below from the text to the edge of the screen.
private struct PersonRowLayout<Avatar: View, Content: View>: View {
    @ViewBuilder let avatar: Avatar
    @ViewBuilder let content: Content
    
    var body: some View {
        HStack(spacing: Spacing.s12) {
            avatar
            content
                .padding(.vertical, Spacing.s10)
                .padding(.trailing, Spacing.s16)
                .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
                .overlay(alignment: .bottom) { SelectDivider() }
        }
        .padding(.leading, Spacing.s16)
    }
}

/// The place of a contact while the address book is being matched.
private struct SkeletonRow: View {
    let nameWidth: CGFloat
    
    var body: some View {
        PersonRowLayout {
            Circle()
                .fill(.select.bgInput)
                .frame(width: 44, height: 44)
        } content: {
            VStack(alignment: .leading, spacing: Spacing.s8) {
                bar(width: nameWidth, height: 13)
                bar(width: nameWidth * 0.6, height: 10)
            }
        }
        .accessibilityHidden(true)
    }
    
    private func bar(width: CGFloat, height: CGFloat) -> some View {
        Capsule(style: .circular)
            .fill(.select.bgInput)
            .frame(width: width, height: height)
    }
}

// MARK: - Previews

struct SelectStartChatScreen_Previews: PreviewProvider, TestablePreview {
    static let viewModel = StartChatScreenViewModel(userSession: UserSessionMock(.init(clientProxy: ClientProxyMock(.init(userID: "@alice:select.test")))),
                                                    analytics: AnalyticsServiceMock(.init()),
                                                    userIndicatorController: UserIndicatorControllerMock(),
                                                    userDiscoveryService: UserDiscoveryServiceMock())
    static let notRequested = SelectStartChatModel(apiClient: SelectAPIClientMock(.existingUser),
                                                   contactsStore: SelectFixedContactsStore(access: .notDetermined),
                                                   defaultCountry: .russia)
    static let denied = SelectStartChatModel(apiClient: SelectAPIClientMock(.existingUser),
                                             contactsStore: SelectFixedContactsStore(access: .denied),
                                             defaultCountry: .russia)
    static let foundByNick = searchModel(query: "olga_sokolova", results: [
        SelectPersonResult(userID: "@olga:select.test", nick: "olga_sokolova", role: .model, matchedBy: .nick, canMessage: true)
    ], access: .denied)
    static let nothingFound = searchModel(query: "olga_sokolova", results: [], access: .notDetermined)
    static let syncing = {
        let contactsStore = SelectFixedContactsStore(access: .authorized)
        let model = SelectStartChatModel(apiClient: SelectAPIClientMock(.existingUser), contactsStore: contactsStore, defaultCountry: .russia)
        // `load()` does nothing without access, so the sync stays unfinished.
        contactsStore.access = .denied
        return model
    }()
    
    static let contacts = contactsModel()
    
    static var previews: some View {
        NavigationStack { SelectStartChatScreen(context: viewModel.context, model: notRequested) }
            .previewDisplayName("Access not requested")
        NavigationStack { SelectStartChatScreen(context: viewModel.context, model: denied) }
            .previewDisplayName("Access denied")
        NavigationStack { SelectStartChatScreen(context: viewModel.context, model: foundByNick) }
            .snapshotPreferences(expect: foundByNick.observe(\.searchResults.isEmpty).map { !$0 })
            .previewDisplayName("Found by nick")
        NavigationStack { SelectStartChatScreen(context: viewModel.context, model: nothingFound) }
            .snapshotPreferences(expect: nothingFound.observe(\.isSearching).map { !$0 })
            .previewDisplayName("Nothing found")
        NavigationStack { SelectStartChatScreen(context: viewModel.context, model: syncing) }
            .previewDisplayName("Syncing")
        NavigationStack { SelectStartChatScreen(context: viewModel.context, model: contacts) }
            .snapshotPreferences(expect: contacts.observe(\.contactNicks.count).map { $0 == 4 })
            .previewDisplayName("Contacts")
    }
    
    static func searchModel(query: String, results: [SelectPersonResult], access: SelectContactsAccess) -> SelectStartChatModel {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.searchPeopleQueryLimitReturnValue = .success(results)
        let model = SelectStartChatModel(apiClient: apiClient, contactsStore: SelectFixedContactsStore(access: access), defaultCountry: .russia,
                                         userProfiles: SelectUserProfiles(profiles: [UserProfile(userID: "@olga:select.test", displayName: "Ольга Соколова")]))
        model.query = query
        return model
    }
    
    /// An address book matched before the snapshot.
    static func contactsModel() -> SelectStartChatModel {
        let onSelect = [("elena", "Елена Новикова", "+79161112201"), ("artem", "Артём Федотов", "+79161112202"),
                        ("irina", "Ирина Лебедева", "+79161112203"), ("maxim", "Максим Громов", "+79161112204")]
        let notOnSelect = [("natalia", "Наталья Кузьмина", "+79161112205"), ("oleg", "Олег Тихонов", "+79161112206"),
                           ("daria", "Дарья Королёва", "+79161112207")]
        let configuration = SelectContactsConfiguration(pepperVersion: 1, pepper: Data("previews".utf8))
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.contactsConfigurationReturnValue = .success(configuration)
        apiClient.matchContactsPepperVersionHashesReturnValue = .success(onSelect.map { id, _, phone in
            SelectContactMatch(hash: SelectContactsService.hash(phone, pepper: configuration.pepper), userID: "@\(id):select.test")
        })
        let nicks = ["@elena:select.test": "elena_novikova", "@artem:select.test": "artem_fedotov",
                     "@irina:select.test": "irina_lebedeva", "@maxim:select.test": "maxim_gromov"]
        apiClient.profileUserIDClosure = { userID in
            .success(SelectProfile(userID: userID, phone: "", nick: nicks[userID] ?? "", cityID: "moscow", role: .model, status: .active, canMessage: true))
        }
        let contactsStore = SelectFixedContactsStore(access: .authorized, contacts: (onSelect + notOnSelect).map { id, name, phone in
            SelectDeviceContact(id: id, name: name, phones: [phone])
        })
        let model = SelectStartChatModel(apiClient: apiClient, contactsStore: contactsStore, defaultCountry: .russia)
        Task {
            await model.load()
            for person in model.contactsOnSelect {
                await model.loadDetails(of: person)
            }
            // Without access the screen doesn't sync again when it appears in the snapshot window.
            contactsStore.access = .denied
        }
        return model
    }
}
