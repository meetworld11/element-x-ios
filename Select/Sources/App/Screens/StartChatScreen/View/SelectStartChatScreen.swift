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
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SelectSearchField(prompt: SL10n.screenSelectNewChatSearch, text: $model.query)
                .padding(.horizontal, Spacing.s16)
                .padding(.bottom, Spacing.s8)
                .accessibilityIdentifier(SelectA11yIdentifiers.newChatSearch)
            content
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .navigationTitle(SL10n.actionSelectNewChat)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(SL10n.actionSelectCancel) {
                    context.send(viewAction: .close)
                }
            }
        }
        .alert(item: $context.alertInfo)
        .task { await model.load() }
    }
    
    @ViewBuilder
    private var content: some View {
        if !model.query.isEmpty {
            List {
                if model.searchResults.isEmpty, !model.isSearching {
                    Text(SL10n.screenSelectNewChatNothingFound)
                        .font(.select.bodySecondary)
                        .foregroundStyle(.select.textSecondary)
                        .listRowSeparator(.hidden)
                } else {
                    section(SL10n.screenSelectNewChatFoundByNick, people: model.searchResults)
                }
            }
            .listStyle(.plain)
        } else {
            switch model.contactsState {
            case .notRequested:
                accessRequest
            case .denied:
                VStack(spacing: Spacing.s16) {
                    SelectWarningBanner(text: SL10n.screenSelectNewChatContactsDenied)
                    Button(SL10n.actionSelectOpenSettings) {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            openURL(url)
                        }
                    }
                    .buttonStyle(.select(fillsWidth: true))
                    Spacer()
                }
                .padding(Spacing.s16)
            case .syncing:
                VStack(spacing: Spacing.s16) {
                    ProgressView(SL10n.screenSelectNewChatSyncing)
                        .tint(.select.accent)
                        .font(.select.bodySecondary)
                        .foregroundStyle(.select.textSecondary)
                    Spacer()
                }
                .frame(maxWidth: .infinity)
                .padding(Spacing.s16)
            case .loaded:
                contactsList
            }
        }
    }
    
    private var accessRequest: some View {
        ScrollView {
            VStack(spacing: Spacing.s16) {
                SelectEmptyState(icon: .addressBook, title: SL10n.screenSelectNewChatAccessTitle, message: SL10n.screenSelectNewChatAccessMessage)
                Button(SL10n.actionSelectAllowAccess) {
                    Task { await model.requestAccess() }
                }
                .buttonStyle(.select(fillsWidth: true))
                .accessibilityIdentifier(SelectA11yIdentifiers.newChatAllowContacts)
            }
            .padding(Spacing.s16)
        }
        .scrollBounceBehavior(.basedOnSize)
    }
    
    private var contactsList: some View {
        List {
            if model.onSelect.isEmpty, model.notOnSelect.isEmpty {
                Text(SL10n.screenSelectNewChatNoContacts)
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textSecondary)
                    .listRowSeparator(.hidden)
            }
            if !model.onSelect.isEmpty {
                section(SL10n.screenSelectNewChatOnSelect, people: model.onSelect)
            }
            if !model.notOnSelect.isEmpty {
                Section {
                    ForEach(model.notOnSelect) { contact in
                        HStack(spacing: Spacing.s12) {
                            SelectAvatar(name: contact.name, size: .list)
                            Text(contact.name)
                                .font(.select.body)
                                .foregroundStyle(.select.textPrimary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            ShareLink(item: SL10n.screenSelectNewChatInviteText) {
                                Text(SL10n.actionSelectInvite)
                                    .font(.select.bodySecondaryEmphasis)
                                    .foregroundStyle(.select.accent)
                            }
                        }
                        .listRowBackground(Color.select.bgScreen)
                    }
                } header: {
                    SelectSectionHeader(title: SL10n.screenSelectNewChatNotOnSelect)
                }
            }
        }
        .listStyle(.plain)
        .accessibilityIdentifier(SelectA11yIdentifiers.newChatContacts)
    }
    
    private func section(_ title: String, people: [SelectStartChatPerson]) -> some View {
        Section {
            ForEach(people) { person in
                PersonRow(person: person) {
                    context.send(viewAction: .selectUser(UserProfile(userID: person.userID, displayName: person.name)))
                }
                .listRowBackground(Color.select.bgScreen)
            }
        } header: {
            SelectSectionHeader(title: title)
        }
    }
}

/// Someone in Select and the button that writes to them, below the name at accessibility sizes.
private struct PersonRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let person: SelectStartChatPerson
    let onWrite: () -> Void
    
    var body: some View {
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout = isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s12)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
        layout {
            HStack(spacing: Spacing.s12) {
                SelectAvatar(name: person.name, size: .list)
                VStack(alignment: .leading, spacing: Spacing.s4) {
                    Text(person.name)
                        .font(.select.bodyEmphasis)
                        .foregroundStyle(.select.textPrimary)
                    if !person.canMessage {
                        Text(SL10n.screenSelectNewChatRestricted)
                            .font(.select.caption)
                            .foregroundStyle(.select.textSecondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if person.canMessage {
                Button(SL10n.actionSelectWrite, action: onWrite)
                    .buttonStyle(.select(.primary, fillsWidth: isStacked))
                    .controlSize(.small)
                    .accessibilityIdentifier(SelectA11yIdentifiers.newChatWrite(person.userID))
            }
        }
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
    ])
    static let nothingFound = searchModel(query: "olga_sokolova", results: [])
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
            .previewLayout(.fixed(width: 402, height: 900))
            .previewDisplayName("Syncing")
        NavigationStack { SelectStartChatScreen(context: viewModel.context, model: contacts) }
            .snapshotPreferences(expect: contacts.observe(\.onSelect.isEmpty).map { !$0 })
            .previewDisplayName("Contacts")
    }
    
    static func searchModel(query: String, results: [SelectPersonResult]) -> SelectStartChatModel {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.searchPeopleQueryLimitReturnValue = .success(results)
        let model = SelectStartChatModel(apiClient: apiClient, contactsStore: SelectFixedContactsStore(access: .denied), defaultCountry: .russia)
        model.query = query
        return model
    }
    
    /// The address book of the Figma frame, matched before the snapshot.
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
        let contactsStore = SelectFixedContactsStore(access: .authorized, contacts: (onSelect + notOnSelect).map { id, name, phone in
            SelectDeviceContact(id: id, name: name, phones: [phone])
        })
        let model = SelectStartChatModel(apiClient: apiClient, contactsStore: contactsStore, defaultCountry: .russia)
        Task {
            await model.load()
            // Without access the screen doesn't sync again when it appears in the snapshot window.
            contactsStore.access = .denied
        }
        return model
    }
}
