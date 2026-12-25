//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import PhotosUI
import SwiftUI

/// «Ваш профиль» at registration.
///
/// The birth date sheet has no preview: the system wheel doesn't snapshot the same twice; the UI test `registrationUnder18` has its picture.
struct SelectRegistrationProfileScreen: View {
    @Bindable var context: SelectRegistrationProfileScreenViewModel.Context
    @State private var photoItem: PhotosPickerItem?
    /// `context.avatar` at the size of the screen.
    @State private var photoThumbnail: UIImage?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    var body: some View {
        ScrollViewReader { scrollView in
            ScrollView {
                // Closer at accessibility sizes, so that the errors stay on the first screen.
                VStack(alignment: .leading, spacing: dynamicTypeSize.isAccessibilitySize ? Spacing.s16 : Spacing.s20) {
                    header
                    avatar
                        .frame(maxWidth: .infinity)
                    fields
                    consents
                    // Pinned, the button would cover the errors at accessibility sizes.
                    if dynamicTypeSize.isAccessibilitySize {
                        continueButton
                    }
                }
                .padding(.horizontal, Spacing.s16)
                .padding(.top, Spacing.s8)
                .padding(.bottom, Spacing.s16)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
            .selectBottomBar(isPresented: !dynamicTypeSize.isAccessibilitySize) { continueButton }
            // With a large text the error can be below the screen. A task, so the error is laid out by the time of the scroll.
            .task(id: errorField) {
                if let errorField {
                    scrollView.scrollTo(errorField, anchor: .bottom)
                }
            }
        }
        .background(Color.select.bgGrouped)
        .toolbarVisibility(.hidden, for: .navigationBar)
        .selectSheet(isPresented: $context.isCityPickerPresented, background: .select.bgGrouped) { cityPicker }
        .selectSheet(isPresented: $context.isBirthDatePickerPresented, background: .select.bgGrouped) {
            SelectBirthDatePicker(birthDate: $context.birthDate, today: context.viewState.today)
        }
        .alert(item: $context.alertInfo)
        .selectAnnouncesError(context.viewState.isNickTaken ? SL10n.screenSelectProfileErrorNickTaken : nil)
        .selectAnnouncesError(context.viewState.isUnderage ? SL10n.screenSelectProfileErrorUnderage : nil)
        .task(id: photoItem) { await loadPhoto() }
    }
    
    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.s8) {
            Text(SL10n.screenSelectProfileTitle)
                .font(.select.titleLarge)
                .foregroundStyle(.select.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(SL10n.screenSelectProfileMessage)
                .font(.select.body)
                .foregroundStyle(.select.textSecondary)
        }
        .padding(.horizontal, Spacing.s8)
    }
    
    private var continueButton: some View {
        Button(SL10n.actionSelectContinue) {
            context.send(viewAction: .continue)
        }
        .buttonStyle(.select(isLoading: context.viewState.isSubmitting, fillsWidth: true))
        .disabled(!context.viewState.canContinue)
        .accessibilityIdentifier(SelectA11yIdentifiers.profileContinue)
    }
    
    private var avatar: some View {
        // Outside the picker's closure, which isn't on the main actor.
        let photo = photo
        return PhotosPicker(selection: $photoItem, matching: .images) { photo }
            .accessibilityLabel(SL10n.screenSelectProfilePhotoA11y)
    }
    
    private var photo: some View {
        // Smaller at accessibility sizes, so that the errors stay on the first screen.
        let size: CGFloat = dynamicTypeSize.isAccessibilitySize ? 80 : 96
        let hasPhoto = photoThumbnail != nil
        return VStack(spacing: Spacing.s8) {
            Group {
                if let photoThumbnail {
                    Image(uiImage: photoThumbnail)
                        .resizable()
                        .scaledToFill()
                        .frame(width: size, height: size)
                        .clipShape(Circle())
                } else if context.displayName.trimmingCharacters(in: .whitespaces).isEmpty {
                    SelectIconView(.camera, size: 40)
                        .foregroundStyle(.select.accent)
                        .frame(width: size, height: size)
                        .background(.select.accentSubtle, in: Circle())
                        // The circle doesn't grow with the text, so neither does its icon.
                        .dynamicTypeSize(.large)
                } else {
                    SelectRemoteImage(url: nil, name: context.displayName, mediaProvider: nil, width: size, height: size)
                }
            }
            .overlay {
                if context.isLoadingPhoto {
                    ProgressView()
                        .frame(width: 44, height: 44)
                        .background(.select.bgScreen, in: Circle())
                }
            }
            Text(hasPhoto ? SL10n.screenSelectProfileChangePhoto : SL10n.screenSelectProfileAddPhoto)
                .font(.select.bodyEmphasis)
                .foregroundStyle(.select.accent)
        }
        .contentShape(Rectangle())
    }
    
    private var fields: some View {
        VStack(spacing: 0) {
            SelectFormField(title: SL10n.screenSelectProfileName,
                            placeholder: SL10n.screenSelectProfileNamePlaceholder,
                            text: $context.displayName,
                            accessibilityIdentifier: SelectA11yIdentifiers.profileName)
                .textContentType(.name)
            divider
            SelectFormField(title: SL10n.screenSelectProfileNick,
                            placeholder: "@nick",
                            text: $context.nickText,
                            errorMessage: context.viewState.isNickTaken ? SL10n.screenSelectProfileErrorNickTaken : nil,
                            accessibilityIdentifier: SelectA11yIdentifiers.profileNick)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .onChange(of: context.nick) { context.send(viewAction: .nickChanged) }
                .id(ErrorField.nick)
            divider
            ProfilePickerRow(title: SL10n.screenSelectProfileCity,
                             value: context.viewState.city?.name,
                             hasChevron: true,
                             accessibilityIdentifier: SelectA11yIdentifiers.profileCity) {
                context.isCityPickerPresented = true
            }
            divider
            ProfilePickerRow(title: SL10n.screenSelectProfileBirthDate,
                             value: context.birthDate?.displayString,
                             errorMessage: context.viewState.isUnderage ? SL10n.screenSelectProfileErrorUnderage : nil,
                             accessibilityIdentifier: SelectA11yIdentifiers.profileBirthDate,
                             errorIdentifier: SelectA11yIdentifiers.profileUnderage) {
                context.isBirthDatePickerPresented = true
            }
            .id(ErrorField.birthDate)
        }
        .selectCard()
    }
    
    private var divider: some View {
        SelectDivider()
            .padding(.leading, Spacing.s16)
    }
    
    private enum ErrorField {
        case nick
        case birthDate
    }
    
    /// The field whose error is shown.
    private var errorField: ErrorField? {
        if context.viewState.isNickTaken {
            .nick
        } else if context.viewState.isUnderage {
            .birthDate
        } else {
            nil
        }
    }
    
    private var consents: some View {
        VStack(spacing: 0) {
            consent(termsText, isOn: $context.acceptsTerms, identifier: SelectA11yIdentifiers.profileTerms)
            divider
            consent(AttributedString(SL10n.screenSelectProfilePersonalDataConsent),
                    isOn: $context.acceptsPersonalData,
                    identifier: SelectA11yIdentifiers.profilePersonalData)
        }
        .selectCard()
    }
    
    /// The text is outside of the toggle: as its label it would swallow the link.
    private func consent(_ text: AttributedString, isOn: Binding<Bool>, identifier: String) -> some View {
        HStack(spacing: Spacing.s12) {
            Text(text)
                .font(.select.bodySecondary)
                .foregroundStyle(.select.textPrimary)
                .tint(.select.accent)
                .frame(maxWidth: .infinity, alignment: .leading)
                // The toggle reads it out; only a link has to be reached on its own.
                .accessibilityHidden(!text.runs.contains { $0.link != nil })
            Toggle(String(text.characters), isOn: isOn)
                .labelsHidden()
                .toggleStyle(.selectSwitch)
                .accessibilityIdentifier(identifier)
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s8)
        .frame(minHeight: 52)
    }
    
    private var termsText: AttributedString {
        let markdown = SL10n.screenSelectProfileTermsConsent(context.viewState.termsURL.absoluteString)
        var text = (try? AttributedString(markdown: markdown)) ?? AttributedString(markdown)
        for run in text.runs where run.link != nil {
            text[run.range].font = .select.bodySecondaryEmphasis
        }
        return text
    }
    
    private var cityPicker: some View {
        SelectBottomSheet(title: SL10n.screenSelectProfileCity, isForm: true, cancel: closeCityPicker) {
            VStack(spacing: 0) {
                ForEach(context.viewState.cities, id: \.id) { city in
                    SelectListRow(title: city.name, accessory: .radio(isSelected: city.id == context.cityID)) {
                        context.cityID = city.id
                        closeCityPicker()
                    }
                }
            }
            .selectCard()
        }
    }
    
    private func closeCityPicker() {
        context.isCityPickerPresented = false
    }
    
    private func loadPhoto() async {
        guard let photoItem else {
            context.isLoadingPhoto = false
            return
        }
        context.isLoadingPhoto = true
        let data = try? await photoItem.loadTransferable(type: Data.self)
        let thumbnail = await data.flatMap(UIImage.init(data:))?.selectThumbnail(filling: 336)
        // Another photo has been picked, and it's loading now.
        guard !Task.isCancelled else { return }
        context.isLoadingPhoto = false
        
        guard let data, let thumbnail else {
            // So that the same photo can be picked again.
            self.photoItem = nil
            context.alertInfo = AlertInfo(id: .photoFailed,
                                          title: SL10n.commonSelectErrorTitle,
                                          message: SL10n.commonSelectErrorPhoto)
            return
        }
        context.avatar = data
        photoThumbnail = thumbnail
    }
}

private extension UIImage {
    /// The image scaled down so that its short side has `side` pixels.
    func selectThumbnail(filling side: CGFloat) async -> UIImage? {
        let ratio = min(1, side / max(1, min(size.width, size.height)))
        return await byPreparingThumbnail(ofSize: CGSize(width: size.width * ratio, height: size.height * ratio))
    }
}

/// A row of the profile card whose value is picked in a sheet, with an error under the title.
private struct ProfilePickerRow: View {
    // Read here, not in the screen: a scroll view's content doesn't follow a change of the screen's environment.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let title: String
    let value: String?
    var errorMessage: String?
    var hasChevron = false
    let accessibilityIdentifier: String
    var errorIdentifier = ""
    let action: () -> Void
    
    private var valueColor: Color {
        if errorMessage != nil {
            .select.danger
        } else if value != nil {
            .select.textPrimary
        } else {
            .select.textSecondary
        }
    }
    
    var body: some View {
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout = isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s2)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
        layout {
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.select.body)
                    .foregroundStyle(.select.textPrimary)
                    .accessibilityHidden(true)
                if let errorMessage {
                    Text(errorMessage)
                        .font(.select.caption)
                        .foregroundStyle(.select.danger)
                        .accessibilityIdentifier(errorIdentifier)
                }
            }
            HStack(spacing: Spacing.s4) {
                Text(value ?? SL10n.actionSelectChoose)
                    .font(.select.body)
                    .foregroundStyle(valueColor)
                if hasChevron {
                    SelectIconView(.caretRight, size: 16)
                        .foregroundStyle(.select.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: isStacked ? .leading : .trailing)
            .accessibilityHidden(true)
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s8)
        .frame(minHeight: 52)
        .overlay {
            // Over the row, not around it: a button would swallow the error, which VoiceOver reads on its own.
            Button(action: action) {
                Color.clear
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(title)
            .accessibilityValue(value ?? SL10n.actionSelectChoose)
            .accessibilityIdentifier(accessibilityIdentifier)
        }
    }
}

/// The birth date wheel sheet.
private struct SelectBirthDatePicker: View {
    @Binding var birthDate: SelectCalendarDate?
    let today: SelectCalendarDate
    @State private var date: Date
    @Environment(\.dismiss) private var dismiss
    
    init(birthDate: Binding<SelectCalendarDate?>, today: SelectCalendarDate) {
        _birthDate = birthDate
        self.today = today
        _date = State(initialValue: (birthDate.wrappedValue ?? SelectCalendarDate(year: today.year - 25, month: 1, day: 1)).date())
    }
    
    var body: some View {
        SelectBottomSheet(title: SL10n.screenSelectProfileBirthDate,
                          isForm: true,
                          cancel: close,
                          confirm: .init(title: SL10n.actionSelectDone, accessibilityIdentifier: SelectA11yIdentifiers.profileBirthDateDone, perform: save)) {
            DatePicker(SL10n.screenSelectProfileBirthDate, selection: $date, in: ...today.date(), displayedComponents: .date)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .frame(maxWidth: .infinity)
                .selectCard()
        }
    }
    
    private func close() {
        dismiss()
    }
    
    private func save() {
        birthDate = SelectCalendarDate(date)
        dismiss()
    }
}

// MARK: - Previews

struct SelectRegistrationProfileScreen_Previews: PreviewProvider, TestablePreview {
    static let today = SelectCalendarDate(year: 2026, month: 12, day: 14)
    static let emptyViewModel = makeViewModel()
    static let filledViewModel = makeViewModel(birthDate: SelectCalendarDate(year: 1997, month: 3, day: 14))
    static let underageViewModel = makeViewModel(birthDate: SelectCalendarDate(year: 2012, month: 3, day: 14), acceptsConsents: false)
    static let nickTakenViewModel = makeViewModel(birthDate: SelectCalendarDate(year: 1997, month: 3, day: 14), isNickTaken: true)
    
    static var previews: some View {
        NavigationStack { SelectRegistrationProfileScreen(context: emptyViewModel.context) }
            .previewLayout(.fixed(width: 402, height: 878))
            .previewDisplayName("Empty")
        NavigationStack { SelectRegistrationProfileScreen(context: filledViewModel.context) }
            .previewLayout(.fixed(width: 402, height: 878))
            .previewDisplayName("Filled")
        NavigationStack { SelectRegistrationProfileScreen(context: underageViewModel.context) }
            .previewLayout(.fixed(width: 402, height: 878))
            .previewDisplayName("Under 18")
        NavigationStack { SelectRegistrationProfileScreen(context: nickTakenViewModel.context) }
            .previewDisplayName("Nick taken")
    }
    
    static func makeViewModel(birthDate: SelectCalendarDate? = nil,
                              acceptsConsents: Bool = true,
                              isNickTaken: Bool = false) -> SelectRegistrationProfileScreenViewModel {
        let viewModel = SelectRegistrationProfileScreenViewModel(token: SelectRegistrationToken(registrationToken: "token", expiresAt: .distantFuture),
                                                                 role: .model,
                                                                 apiClientFactory: .mock(SelectAPIClientMock(.newUser)),
                                                                 sessionLoginService: SelectSessionLoginServiceMock(),
                                                                 termsURL: URL(string: "https://select.test/terms")!,
                                                                 today: today)
        if let birthDate {
            viewModel.context.displayName = "Анна Смирнова"
            viewModel.context.nick = "anna_smirnova"
            viewModel.context.cityID = "moscow"
            viewModel.context.birthDate = birthDate
            viewModel.context.acceptsTerms = acceptsConsents
            viewModel.context.acceptsPersonalData = acceptsConsents
            viewModel.state.cities = SelectContract.response(SelectCitiesResponse.self, of: .cities).cities
        }
        viewModel.state.isNickTaken = isNickTaken
        return viewModel
    }
}
