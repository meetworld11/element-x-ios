//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Replaces the upstream `UserDetailsEditScreen` (Figma «Редактирование профиля» 2004:291): the photo and the name as
/// upstream, the nick and the city from the Select profile, the phone number to look at.
struct SelectUserDetailsEditScreen: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Bindable var context: UserDetailsEditScreenViewModel.Context
    /// The screen's own: the coordinator makes a new one on each of its updates.
    @State var model: SelectProfileEditModel
    @State private var isPickingCity = false
    @State private var isConfirmingLeave = false
    @State private var isAboveHomeIndicator = true
    @FocusState private var focusedField: Field?
    
    private enum Field {
        case name
        case nick
    }
    
    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s24) {
                    avatar
                        .frame(maxWidth: .infinity)
                    fields
                    // Pinned, the button would cover the fields at accessibility sizes.
                    if dynamicTypeSize.isAccessibilitySize {
                        saveButton
                    }
                }
                .padding(.horizontal, Spacing.s20)
                .padding(.vertical, Spacing.s16)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
            
            if !dynamicTypeSize.isAccessibilitySize {
                saveButton
                    .padding(.horizontal, Spacing.s20)
                    .padding(.bottom, isAboveHomeIndicator ? 0 : Spacing.s16)
            }
        }
        .selectReadHomeIndicator($isAboveHomeIndicator)
        .background(Color.select.bgScreen)
        .selectPlainNavigationBar()
        .navigationBarBackButtonHidden(hasChanges)
        .selectNavigationTitle(SL10n.screenSelectProfileEditTitle)
        .toolbar {
            if hasChanges {
                SelectLeadingToolbarItem { backButton }
            }
        }
        .selectSheet(isPresented: $isPickingCity) { cityPicker }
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
                .foregroundStyle(.select.accent)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(SL10n.a11yBack)
    }
    
    // MARK: - Photo
    
    private var avatar: some View {
        Button { context.send(viewAction: .presentMediaSource) } label: {
            photo
                .overlay(alignment: .bottomTrailing) {
                    if context.viewState.canEditAvatar {
                        SelectIconView(.cameraFill, size: 20)
                            .foregroundStyle(.select.textOnAccent)
                            .frame(width: 32, height: 32)
                            .background(.select.accent, in: Circle())
                            .padding(Spacing.s4)
                            .background(.select.bgScreen, in: Circle())
                            .offset(x: Spacing.s4, y: Spacing.s4)
                            // The photo doesn't grow with the text, so neither does the icon on it.
                            .dynamicTypeSize(.large)
                    }
                }
                .confirmationDialog("", isPresented: $context.showMediaSheet) { photoSources }
        }
        .buttonStyle(.plain)
        .disabled(!context.viewState.canEditAvatar)
        .accessibilityLabel(SL10n.screenSelectProfilePhotoA11y)
    }
    
    @ViewBuilder
    private var photo: some View {
        if let url = context.viewState.localMedia?.thumbnailURL {
            AsyncImage(url: url) { image in
                image.resizable().scaledToFill()
            } placeholder: {
                ProgressView()
            }
            .frame(width: 112, height: 112)
            .clipShape(RoundedRectangle(cornerRadius: Radius.avatarSmall, style: .continuous))
        } else {
            SelectRemoteImage(url: context.viewState.selectedAvatarURL,
                              name: context.viewState.currentUserProfile.displayName ?? "",
                              mediaProvider: context.mediaProvider, width: 112, height: 112)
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
        VStack(alignment: .leading, spacing: Spacing.s8) {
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
                    SelectDivider()
                    nickRow
                    SelectDivider()
                    cityRow
                    SelectDivider()
                    ProfileEditRow(title: SL10n.screenSelectProfilePhone) {
                        Text(SelectPhoneNumber.display(e164: profile.phone))
                            .accessibilityIdentifier(SelectA11yIdentifiers.profilePhone)
                    }
                    .accessibilityElement(children: .combine)
                } else if model.isLoading, !model.hasFailedLoading {
                    SelectDivider()
                    ProgressView()
                        .frame(maxWidth: .infinity, minHeight: 52)
                }
            }
            .selectCard()
            
            if model.hasFailedLoading {
                SelectWarningBanner(text: SL10n.screenSelectProfileLoadFailed,
                                    style: .card,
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
    
    @ViewBuilder
    private var nickRow: some View {
        ProfileEditRow(title: SL10n.screenSelectProfileNick, isError: model.nickError != nil) {
            TextField(SL10n.screenSelectProfileNick, text: $model.nickText, prompt: prompt("@nick"))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .focused($focusedField, equals: .nick)
                .accessibilityIdentifier(SelectA11yIdentifiers.profileNick)
        }
        .onTapGesture { focusedField = .nick }
        .selectKeepsKeyboard()
        .selectAnnouncesError(model.nickError?.message)
        if let error = model.nickError {
            SelectDivider()
            Text(error.message)
                .font(.select.caption)
                .foregroundStyle(.select.danger)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Spacing.s16)
                .padding(.vertical, Spacing.s12)
        }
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
        SelectBottomSheet(title: SL10n.screenSelectProfileCity, titleFont: .select.titleSection, horizontalPadding: Spacing.s16) {
            VStack(spacing: 0) {
                ForEach(model.cities, id: \.id) { city in
                    SelectListRow(title: city.name, accessory: .radio(isSelected: city.id == model.cityID), minHeight: 48) {
                        model.cityID = city.id
                        isPickingCity = false
                    }
                }
            }
            .selectCard()
        }
        .overlay(alignment: .topTrailing) {
            Button {
                isPickingCity = false
            } label: {
                SelectIconView(.x, size: 22)
                    .foregroundStyle(.select.textSecondary)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(SL10n.actionSelectClose)
            .padding(.trailing, Spacing.s8)
            // On the line of the title, below the handle.
            .padding(.top, Spacing.s20)
        }
    }
    
    private func prompt(_ text: String) -> Text {
        Text(text).foregroundStyle(.select.textSecondary)
    }
    
    // MARK: - Saving
    
    private var saveButton: some View {
        Button(SL10n.actionSelectSave, action: save)
            .buttonStyle(.select(isLoading: model.isSaving, fillsWidth: true))
            .disabled(!model.isSaving && !model.canSave(context.viewState))
    }
    
    private func save() {
        focusedField = nil
        Task { await model.save(context) }
    }
}

/// A field of the card: the title and its value, the value below at accessibility sizes, where both don't fit in one line.
private struct ProfileEditRow<Value: View>: View {
    // Read here, not in the screen: a scroll view's content doesn't follow a change of the screen's environment.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let title: String
    var isError = false
    @ViewBuilder let value: Value
    
    var body: some View {
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout = isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s4)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
        layout {
            Text(title)
                .foregroundStyle(.select.textPrimary)
            value
                .multilineTextAlignment(isStacked ? .leading : .trailing)
                .frame(maxWidth: .infinity, alignment: isStacked ? .leading : .trailing)
                .foregroundStyle(isError ? .select.danger : .select.textSecondary)
        }
        .font(.select.body)
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, isStacked ? Spacing.s8 : 0)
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
