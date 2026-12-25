//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Replaces the upstream `StartChatScreen` with «Новый чат» (Figma 1:2916); opening or creating the DM stays upstream.
struct SelectStartChatScreen: View {
    @ObservedObject var context: StartChatScreenViewModel.Context
    @State var model: SelectStartChatModel
    @Environment(\.openURL) private var openURL
    /// A sheet, unlike a whole screen, starts right at its edge.
    @State private var isInSheet = false
    /// Until the chat opens or fails to: a second tap would create a second chat.
    @State private var isOpeningChat = false
    @FocusState private var isSearchFocused: Bool
    
    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.top, isInSheet ? Spacing.s16 : 0)
            // Without the access the search goes under the way to give it (Figma 1:2802).
            if model.contactsState != .denied {
                searchField()
                    .padding(.horizontal, Spacing.s16)
            }
            ScrollView {
                content
                    .padding(.horizontal, Spacing.s16)
                    .padding(.bottom, Spacing.s16)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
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
    
    /// The title in the middle and «Отмена» on one line; at the large text sizes the button goes above.
    private var header: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Spacing.s12) {
                cancelButton
                    .hidden()
                title
                    .frame(maxWidth: .infinity)
                cancelButton
            }
            VStack(spacing: 0) {
                cancelButton
                    .frame(maxWidth: .infinity, alignment: .trailing)
                title
            }
        }
        .padding(.horizontal, Spacing.s16)
    }
    
    private var title: some View {
        Text(SL10n.actionSelectNewChat)
            .font(.select.bodyEmphasis)
            .foregroundStyle(.select.textPrimary)
            .accessibilityAddTraits(.isHeader)
    }
    
    private var cancelButton: some View {
        SelectHeaderButton(title: SL10n.actionSelectCancel) {
            context.send(viewAction: .close)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, Spacing.s4)
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }
    
    private func searchField(minHeight: CGFloat = 40) -> some View {
        SelectSearchField(prompt: SL10n.screenSelectNewChatSearch, text: $model.query, minHeight: minHeight)
            .focused($isSearchFocused)
            .accessibilityIdentifier(SelectA11yIdentifiers.newChatSearch)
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
        VStack(spacing: Spacing.s32) {
            SelectEmptyState(icon: .addressBook,
                             title: SL10n.screenSelectNewChatAccessTitle,
                             message: SL10n.screenSelectNewChatAccessMessage,
                             size: .large,
                             verticalPadding: 0)
            VStack(spacing: Spacing.s8) {
                Button(SL10n.actionSelectAllowAccess) {
                    Task { await model.requestAccess() }
                }
                .buttonStyle(.select(size: .medium, fillsWidth: true))
                .accessibilityIdentifier(SelectA11yIdentifiers.newChatAllowContacts)
                Button(SL10n.actionSelectSearchByNick) { isSearchFocused = true }
                    .buttonStyle(.select(.text, size: .medium, fillsWidth: true, isEmphasized: true))
            }
        }
        .padding(Spacing.s16)
        .selectCenteredInScreen(heightShare: 0.9)
    }
    
    private var accessDenied: some View {
        VStack(spacing: Spacing.s24) {
            SelectWarningBanner(text: SL10n.screenSelectNewChatContactsDenied,
                                style: .callout(title: SL10n.screenSelectNewChatContactsDeniedTitle, icon: .lockSimple))
                .padding(.bottom, Spacing.s16)
            Button(SL10n.actionSelectOpenSettings) {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    openURL(url)
                }
            }
            .buttonStyle(.select(size: .medium, fillsWidth: true))
            searchField(minHeight: 44)
            if !model.query.isEmpty {
                searchResults
            }
        }
        .padding(.top, Spacing.s12)
    }
    
    private var syncing: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Spacing.s12) {
                ProgressView()
                    .tint(.select.accent)
                Text(SL10n.screenSelectNewChatSyncing)
                    .font(.select.bodySecondaryEmphasis)
                    .foregroundStyle(.select.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(Spacing.s16)
            .background(.select.bgSecondary, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .padding(.top, Spacing.s16)
            
            Text(SL10n.screenSelectNewChatOnSelect)
                .font(.select.bodySecondaryEmphasis)
                .foregroundStyle(.select.textSecondary)
                .accessibilityAddTraits(.isHeader)
                .padding(.top, Spacing.s24)
                .padding(.bottom, Spacing.s8)
            ForEach(Self.skeletonWidths, id: \.name) { widths in
                SkeletonRow(nameWidth: widths.name, nickWidth: widths.nick, showsDivider: widths.name != Self.skeletonWidths.last?.name)
            }
        }
    }
    
    /// The grey bars of Figma 1:2854.
    private static let skeletonWidths: [(name: CGFloat, nick: CGFloat)] = [(166, 106), (211, 136), (145, 181), (187, 91), (157, 121), (199, 115)]
    
    private var contactsList: some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            if model.contactsOnSelect.isEmpty, model.contactsNotOnSelect.isEmpty {
                Text(SL10n.screenSelectNewChatNoContacts)
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textSecondary)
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
        SelectSectionHeader(title: title, style: .title, leadingPadding: 0)
            .padding(.top, Spacing.s24)
            .padding(.bottom, Spacing.s8)
    }
    
    private func contactRow(_ person: SelectStartChatPerson) -> some View {
        PersonRow(name: person.name,
                  subtitle: model.contactNicks[person.userID].map { "@\($0)" },
                  minHeight: 48,
                  showsDivider: person.id != model.contactsOnSelect.last?.id) {
            SelectRemoteImage(url: model.avatarURL(of: person), name: person.name, mediaProvider: context.mediaProvider, width: 44, height: 44)
        } action: { fillsWidth in
            Button(SL10n.actionSelectWrite) { write(to: person) }
                .buttonStyle(.select(size: .compact, fillsWidth: fillsWidth, horizontalPadding: Spacing.s16))
                .accessibilityLabel(SL10n.a11ySelectWrite(person.name))
                .accessibilityIdentifier(SelectA11yIdentifiers.newChatWrite(person.userID))
        }
        .task { await model.loadDetails(of: person) }
    }
    
    private func inviteRow(_ contact: SelectDeviceContact) -> some View {
        PersonRow(name: contact.name, showsDivider: contact.id != model.contactsNotOnSelect.last?.id) {
            SelectAvatar(name: contact.name, size: .list)
        } action: { _ in
            ShareLink(item: SL10n.screenSelectNewChatInviteText) {
                Text(SL10n.actionSelectInvite)
                    .font(.select.bodySecondaryEmphasis)
                    .foregroundStyle(.select.accent)
                    .padding(.horizontal, Spacing.s8)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(SL10n.a11ySelectInvite(contact.name))
        }
    }
    
    @ViewBuilder
    private var searchResults: some View {
        if !model.searchResults.isEmpty {
            LazyVStack(alignment: .leading, spacing: 0) {
                SelectSectionHeader(title: SL10n.screenSelectNewChatFoundByNick, leadingPadding: 0)
                    .padding(.top, model.contactsState == .denied ? 0 : Spacing.s24)
                    .padding(.bottom, Spacing.s8)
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
                                              // Without the access the search has a gap below already.
                                              verticalPadding: model.contactsState == .denied ? 0 : Spacing.s32)
            if model.contactsState == .denied {
                emptyState
            } else {
                emptyState.selectCenteredInScreen(heightShare: 0.81)
            }
        }
    }
    
    /// Figma 1:2802.
    private func foundRow(_ person: SelectStartChatPerson) -> some View {
        let name = model.name(of: person)
        return PersonRow(name: name,
                         nameFont: .select.bodyEmphasis,
                         subtitle: person.canMessage ? SL10n.screenSelectNewChatOnSelect : SL10n.screenSelectNewChatRestricted,
                         minHeight: 58) {
            SelectRemoteImage(url: model.avatarURL(of: person),
                              // The initials leave out the «@» of a nick.
                              name: name.hasPrefix("@") ? String(name.dropFirst()) : name,
                              mediaProvider: context.mediaProvider,
                              width: 56, height: 56, cornerRadius: Radius.avatar)
        } action: { fillsWidth in
            if person.canMessage {
                Button(SL10n.actionSelectWrite) { write(to: person) }
                    .buttonStyle(.select(.secondary, size: .capsule, fillsWidth: fillsWidth))
                    .accessibilityLabel(SL10n.a11ySelectWrite(name))
                    .accessibilityIdentifier(SelectA11yIdentifiers.newChatWrite(person.userID))
            }
        }
    }
    
    private func write(to person: SelectStartChatPerson) {
        guard !isOpeningChat else { return }
        isOpeningChat = true
        context.send(viewAction: .selectUser(UserProfile(userID: person.userID, displayName: model.name(of: person))))
    }
}

/// Someone in the list with an action at the end, below the name at the accessibility sizes.
private struct PersonRow<Avatar: View, Action: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let name: String
    var nameFont: Font = .select.bodyMedium
    var subtitle: String?
    /// Without the paddings and the line: 48 pt for a contact, also until the nick loads, 58 pt for someone found (Figma 1:2916, 1:2802).
    var minHeight: CGFloat = 44
    var showsDivider = true
    @ViewBuilder let avatar: Avatar
    /// Told whether it has the whole width.
    @ViewBuilder let action: (_ fillsWidth: Bool) -> Action
    
    var body: some View {
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout = isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s12)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
        VStack(spacing: 0) {
            layout {
                content
                action(isStacked)
            }
            .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .leading)
            .padding(.vertical, Spacing.s10)
            if showsDivider {
                SelectDivider()
            }
        }
    }
    
    private var content: some View {
        HStack(spacing: Spacing.s12) {
            avatar
            VStack(alignment: .leading, spacing: 0) {
                Text(name)
                    .font(nameFont)
                    .foregroundStyle(.select.textPrimary)
                if let subtitle {
                    Text(subtitle)
                        .font(.select.bodySecondary)
                        .foregroundStyle(.select.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// The place of a contact while the address book is being matched (Figma 1:2854).
private struct SkeletonRow: View {
    let nameWidth: CGFloat
    let nickWidth: CGFloat
    let showsDivider: Bool
    
    var body: some View {
        HStack(spacing: Spacing.s12) {
            Circle()
                .fill(.select.bgSecondary)
                .frame(width: 56, height: 56)
            VStack(alignment: .leading, spacing: Spacing.s8) {
                bar(width: nameWidth, height: 16)
                bar(width: nickWidth, height: 12)
            }
            .padding(.vertical, Spacing.s4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .bottom) {
                if showsDivider {
                    SelectDivider()
                }
            }
        }
        .padding(.vertical, Spacing.s10)
        .accessibilityHidden(true)
    }
    
    /// No `Radius` token is as small as the frame's 4 pt.
    private func bar(width: CGFloat, height: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: Spacing.s4, style: .continuous)
            .fill(.select.bgSecondary)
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
            .previewLayout(.fixed(width: 402, height: 900))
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
