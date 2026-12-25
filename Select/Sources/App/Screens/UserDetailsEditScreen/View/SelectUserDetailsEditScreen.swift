//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Replaces the upstream `UserDetailsEditScreen`: the photo and the name as
/// upstream, the nick and the city from the Select profile, the phone number to look at.
struct SelectUserDetailsEditScreen: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var context: UserDetailsEditScreenViewModel.Context
    /// The screen's own: the coordinator makes a new one on each of its updates.
    @State var model: SelectProfileEditModel
    @State private var isPickingCity = false
    @State private var isConfirmingLeave = false
    @FocusState private var focusedField: Field?
    
    private enum Field {
        case name
        case nick
    }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s20) {
                avatar
                    .frame(maxWidth: .infinity)
                fields
            }
            .padding(Spacing.s16)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .background(Color.select.bgGrouped)
        .selectPlainNavigationBar()
        .navigationBarBackButtonHidden(hasChanges)
        .selectNavigationTitle(SL10n.screenSelectProfileEditTitle)
        .toolbar {
            if hasChanges {
                ToolbarItem(placement: .topBarLeading) { backButton }
            }
            ToolbarItem(placement: .topBarTrailing) { saveButton }
        }
        .selectSheet(isPresented: $isPickingCity, background: .select.bgGrouped) { cityPicker }
        .alert(item: $context.alertInfo)
        .alert(SL10n.commonSelectErrorTitle, isPresented: hasFailed, presenting: model.saveFailure) { _ in
            Button(SL10n.actionSelectDone) { }
        } message: { failure in
            Text(failure.message)
        }
        .alert(SL10n.screenSelectProfileUnsavedTitle, isPresented: $isConfirmingLeave) {
            Button(SL10n.actionSelectSave, action: save)
                .disabled(!model.canSave(context.viewState))
            Button(SL10n.actionSelectDontSave, role: .destructive) { dismiss() }
            Button(SL10n.actionSelectCancel, role: .cancel) { }
        }
        .task { await model.load() }
    }
    
    private var hasChanges: Bool {
        model.hasChanges(context.viewState)
    }
    
    private var hasFailed: Binding<Bool> {
        Binding { model.saveFailure != nil } set: { _ in model.dismissFailure() }
    }
    
    /// In place of the system back button: asks about the changes first.
    private var backButton: some View {
        Button { isConfirmingLeave = true } label: {
            SelectIconView(.caretLeft)
                .foregroundStyle(.select.textPrimary)
        }
        .accessibilityLabel(SL10n.a11yBack)
    }
    
    // MARK: - Photo
    
    private var avatar: some View {
        Button { context.send(viewAction: .presentMediaSource) } label: {
            VStack(spacing: Spacing.s8) {
                photo
                if context.viewState.canEditAvatar {
                    Text(SL10n.screenSelectProfileChangePhoto)
                        .font(.select.bodySecondaryEmphasis)
                        .foregroundStyle(.select.accent)
                }
            }
            .contentShape(Rectangle())
            .confirmationDialog("", isPresented: $context.showMediaSheet) { photoSources }
        }
        .buttonStyle(.plain)
        .disabled(!context.viewState.canEditAvatar)
        .accessibilityLabel(context.viewState.canEditAvatar ? SL10n.screenSelectProfileChangePhoto : SL10n.screenSelectProfilePhotoA11y)
    }
    
    @ViewBuilder
    private var photo: some View {
        if let url = context.viewState.localMedia?.thumbnailURL {
            AsyncImage(url: url) { image in
                image.resizable().scaledToFill()
            } placeholder: {
                ProgressView()
            }
            .frame(width: 96, height: 96)
            .clipShape(Circle())
        } else {
            SelectRemoteImage(url: context.viewState.selectedAvatarURL,
                              name: context.viewState.currentUserProfile.displayName ?? "",
                              mediaProvider: context.mediaProvider, width: 96, height: 96)
        }
    }
    
    @ViewBuilder
    private var photoSources: some View {
        Button(L10n.actionTakePhoto) { context.send(viewAction: .displayCameraPicker) }
        Button(L10n.actionChoosePhoto) { context.send(viewAction: .displayMediaPicker) }
        Button(L10n.actionChooseFile) { context.send(viewAction: .displayFilePicker) }
        if context.viewState.showDeleteImageAction {
            Button(L10n.actionRemove, role: .destructive) { context.send(viewAction: .removeImage) }
        }
    }
    
    // MARK: - Fields
    
    private var fields: some View {
        VStack(alignment: .leading, spacing: model.hasFailedLoading ? Spacing.s16 : Spacing.s8) {
            VStack(spacing: 0) {
                ProfileEditRow(title: SL10n.screenSelectProfileName) {
                    TextField(SL10n.screenSelectProfileName, text: $context.name, prompt: prompt(SL10n.screenSelectProfileName))
                        .textContentType(.name)
                        .focused($focusedField, equals: .name)
                        .disabled(!context.viewState.canEditDisplayName)
                        .accessibilityIdentifier(SelectA11yIdentifiers.profileName)
                }
                .onTapGesture { focusedField = .name }
                .selectKeepsKeyboard()
                if let profile = model.profile {
                    rowDivider
                    nickRow
                    rowDivider
                    cityRow
                    rowDivider
                    ProfileEditRow(title: SL10n.screenSelectProfilePhone) {
                        Text(SelectPhoneNumber.display(e164: profile.phone))
                            .accessibilityIdentifier(SelectA11yIdentifiers.profilePhone)
                    }
                    .accessibilityElement(children: .combine)
                } else if model.isLoading, !model.hasFailedLoading {
                    rowDivider
                    ProgressView()
                        .frame(maxWidth: .infinity, minHeight: 52)
                }
            }
            .selectCard()
            
            if model.hasFailedLoading {
                SelectWarningBanner(text: SL10n.screenSelectProfileLoadFailed,
                                    style: .card(),
                                    action: .init(title: SL10n.actionSelectRetry) { Task { await model.retryLoading() } })
            }
            if model.profile != nil {
                Text(SL10n.screenSelectProfilePhoneFootnote)
                    .font(.select.caption)
                    .foregroundStyle(.select.textSecondary)
                    .padding(.horizontal, Spacing.s16)
            }
        }
    }
    
    private var rowDivider: some View {
        SelectDivider()
            .padding(.leading, Spacing.s16)
    }
    
    private var nickRow: some View {
        ProfileEditRow(title: SL10n.screenSelectProfileNick, errorMessage: model.nickError?.message) {
            TextField(SL10n.screenSelectProfileNick, text: $model.nickText, prompt: prompt("@nick"))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .focused($focusedField, equals: .nick)
                .accessibilityIdentifier(SelectA11yIdentifiers.profileNick)
        }
        .onTapGesture { focusedField = .nick }
        .selectKeepsKeyboard()
        .selectAnnouncesError(model.nickError?.message)
    }
    
    private var cityRow: some View {
        Button {
            focusedField = nil
            isPickingCity = true
        } label: {
            ProfileEditRow(title: SL10n.screenSelectProfileCity) {
                HStack(spacing: Spacing.s4) {
                    Text(model.cityName ?? "")
                    SelectIconView(.caretRight, size: 16)
                }
            }
        }
        .buttonStyle(.plain)
        .disabled(model.cities.isEmpty)
        .accessibilityIdentifier(SelectA11yIdentifiers.profileCity)
    }
    
    private var cityPicker: some View {
        SelectBottomSheet(title: SL10n.screenSelectProfileCity, isForm: true, cancel: { isPickingCity = false }, content: {
            VStack(spacing: 0) {
                ForEach(model.cities, id: \.id) { city in
                    SelectListRow(title: city.name, accessory: .radio(isSelected: city.id == model.cityID), minHeight: 48) {
                        model.cityID = city.id
                        isPickingCity = false
                    }
                }
            }
            .selectCard()
        })
    }
    
    private func prompt(_ text: String) -> Text {
        Text(text).foregroundStyle(.select.textSecondary)
    }
    
    // MARK: - Saving
    
    @ViewBuilder
    private var saveButton: some View {
        if model.isSaving {
            ProgressView()
        } else {
            SelectHeaderButton(title: SL10n.actionSelectSave, font: .select.bodyEmphasis, action: save)
                .disabled(!model.canSave(context.viewState))
                // The bar doesn't grow with the text, as its title.
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
    }
    
    private func save() {
        focusedField = nil
        Task { await model.save(context) }
    }
}

/// A field of the card: the title and its value, the value below at accessibility sizes, where both don't fit in one line.
///
/// The error takes the whole width under them: next to a long one no place would be left for the nick.
private struct ProfileEditRow<Value: View>: View {
    // Read here, not in the screen: a scroll view's content doesn't follow a change of the screen's environment.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let title: String
    var errorMessage: String?
    @ViewBuilder let value: Value
    
    var body: some View {
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout = isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s4)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
        VStack(alignment: .leading, spacing: 0) {
            layout {
                Text(title)
                    .foregroundStyle(.select.textPrimary)
                value
                    .multilineTextAlignment(isStacked ? .leading : .trailing)
                    .frame(maxWidth: .infinity, alignment: isStacked ? .leading : .trailing)
                    .foregroundStyle(errorMessage == nil ? .select.textSecondary : .select.danger)
            }
            .font(.select.body)
            if let errorMessage {
                Text(errorMessage)
                    .font(.select.caption)
                    .foregroundStyle(.select.danger)
            }
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s8)
        .frame(minHeight: 52)
        .contentShape(Rectangle())
    }
}

// MARK: - Previews

struct SelectUserDetailsEditScreen_Previews: PreviewProvider, TestablePreview {
    static let profile = SelectProfile(userID: "@anna:select.test", phone: "+79161234567", nick: "anna_smirnova", cityID: "moscow",
                                       role: .model, status: .active, canMessage: false)
    static let viewModel = makeViewModel()
    static let nickTakenViewModel = makeViewModel()
    static let nickInvalidViewModel = makeViewModel()
    static let notLoadedViewModel = makeViewModel()
    
    static var previews: some View {
        screen(viewModel, model: makeModel())
            .previewLayout(.fixed(width: 402, height: 878))
            .previewDisplayName("Profile")
        screen(nickTakenViewModel, model: makeModel(nick: "anna", isNickTaken: true))
            .previewLayout(.fixed(width: 402, height: 878))
            .previewDisplayName("Nick taken")
        screen(nickInvalidViewModel, model: makeModel(nick: "ан"))
            .previewLayout(.fixed(width: 402, height: 878))
            .previewDisplayName("Nick invalid")
        screen(notLoadedViewModel, model: makeModel(isLoaded: false))
            .previewLayout(.fixed(width: 402, height: 878))
            .previewDisplayName("Not loaded")
    }
    
    static func screen(_ viewModel: UserDetailsEditScreenViewModel, model: SelectProfileEditModel) -> some View {
        NavigationStack {
            SelectUserDetailsEditScreen(context: viewModel.context, model: model)
        }
    }
    
    static func makeModel(nick: String? = nil, isNickTaken: Bool = false, isLoaded: Bool = true) -> SelectProfileEditModel {
        let cities = [SelectCity(id: "moscow", name: "Москва", groupCount: 12), SelectCity(id: "spb", name: "Петербург", groupCount: 7)]
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.profileUserIDReturnValue = isLoaded ? .success(profile) : .failure(.network)
        apiClient.citiesReturnValue = isLoaded ? .success(cities) : .failure(.network)
        return SelectProfileEditModel(apiClient: apiClient, userID: profile.userID, profile: isLoaded ? profile : nil,
                                      cities: isLoaded ? cities : [], nick: nick, isNickTaken: isNickTaken, hasFailedLoading: !isLoaded)
    }
    
    static func makeViewModel() -> UserDetailsEditScreenViewModel {
        let clientProxy = ClientProxyMock(.init(userID: profile.userID, displayName: "Анна Смирнова"))
        return UserDetailsEditScreenViewModel(userSession: UserSessionMock(.init(clientProxy: clientProxy)),
                                              mediaUploadingPreprocessor: .init(userSettings: .mock()),
                                              appMediator: AppMediatorMock(.init()),
                                              userIndicatorController: UserIndicatorControllerMock())
    }
}
