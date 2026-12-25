//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import PhotosUI
import SwiftUI

/// «Ваш профиль» at registration (Figma 1:70; empty 1:5507, under 18 1:5467, birth date 1:5625).
///
/// The birth date sheet has no preview: the system wheel doesn't snapshot the same twice; the UI test `registrationUnder18` has its picture.
struct SelectRegistrationProfileScreen: View {
    @Bindable var context: SelectRegistrationProfileScreenViewModel.Context
    @State private var photoItem: PhotosPickerItem?
    /// `context.avatar` at the size of the screen.
    @State private var photoThumbnail: UIImage?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var isAboveHomeIndicator = true
    @FocusState private var focusedField: Field?
    
    private enum Field {
        case name
        case nick
    }
    
    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { scrollView in
                ScrollView {
                    // Closer at accessibility sizes, so that the errors stay on the first screen.
                    VStack(alignment: .leading, spacing: dynamicTypeSize.isAccessibilitySize ? Spacing.s16 : Spacing.s24) {
                        Text(SL10n.screenSelectProfileTitle)
                            .font(.select.titleLarge)
                            .foregroundStyle(.select.textPrimary)
                            .accessibilityAddTraits(.isHeader)
                        avatar
                            .frame(maxWidth: .infinity)
                        fields
                        consents
                        // Pinned, the button would cover the errors at accessibility sizes.
                        if dynamicTypeSize.isAccessibilitySize {
                            continueButton
                        }
                    }
                    .padding(.horizontal, Spacing.s20)
                    .padding(.bottom, Spacing.s16)
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollDismissesKeyboard(.interactively)
                // With a large text the error can be below the screen. A task, so the error is laid out by the time of the scroll.
                .task(id: errorField) {
                    if let errorField {
                        scrollView.scrollTo(errorField, anchor: .bottom)
                    }
                }
            }
            
            if !dynamicTypeSize.isAccessibilitySize {
                continueButton
                    .padding(.horizontal, Spacing.s20)
                    .padding(.bottom, isAboveHomeIndicator ? 0 : Spacing.s16)
            }
        }
        .selectReadHomeIndicator($isAboveHomeIndicator)
        .background(Color.select.bgScreen)
        .toolbarVisibility(.hidden, for: .navigationBar)
        .selectSheet(isPresented: $context.isCityPickerPresented) { cityPicker }
        .selectSheet(isPresented: $context.isBirthDatePickerPresented) {
            SelectBirthDatePicker(birthDate: $context.birthDate, today: context.viewState.today)
        }
        .alert(item: $context.alertInfo)
        .selectAnnouncesError(context.viewState.isNickTaken ? SL10n.screenSelectProfileErrorNickTaken : nil)
        .selectAnnouncesError(context.viewState.isUnderage ? SL10n.screenSelectProfileErrorUnderage : nil)
        .task(id: photoItem) { await loadPhoto() }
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
        let size: CGFloat = dynamicTypeSize.isAccessibilitySize ? 88 : 112
        return Group {
            if let photoThumbnail {
                Image(uiImage: photoThumbnail)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size, height: size)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.avatarSmall, style: .continuous))
            } else {
                // An arch (Figma 1:5507).
                let topCorner = min(50, size / 2)
                let shape = UnevenRoundedRectangle(cornerRadii: .init(topLeading: topCorner,
                                                                      bottomLeading: Radius.avatarSmall,
                                                                      bottomTrailing: Radius.avatarSmall,
                                                                      topTrailing: topCorner))
                SelectIconView(.camera, size: 32)
                    .foregroundStyle(.select.textSecondary)
                    .frame(width: size, height: size)
                    .background(.select.bgSecondary, in: shape)
                    .overlay { shape.strokeBorder(.select.borderDivider, lineWidth: 1) }
            }
        }
        .overlay {
            if context.isLoadingPhoto {
                ProgressView()
                    .frame(width: 44, height: 44)
                    .background(.select.bgScreen, in: Circle())
            }
        }
        .overlay(alignment: .bottomTrailing) {
            // The white ring is a larger circle below: drawn over the edge of the green one, it would let the green through.
            SelectIconView(.cameraFill, size: 20)
                .foregroundStyle(.select.textOnAccent)
                .frame(width: 32, height: 32)
                .background(.select.accent, in: Circle())
                .padding(Spacing.s4)
                .background(.select.bgScreen, in: Circle())
                .offset(x: Spacing.s4, y: Spacing.s4)
        }
        // The photo doesn't grow with the text, so neither do the icons on it.
        .dynamicTypeSize(.large)
    }
    
    private var fields: some View {
        VStack(alignment: .leading, spacing: Spacing.s8) {
            VStack(spacing: 0) {
                ProfileFieldRow(title: SL10n.screenSelectProfileName) {
                    TextField(SL10n.screenSelectProfileName, text: $context.displayName, prompt: prompt(SL10n.screenSelectProfileName))
                        .textContentType(.name)
                        .focused($focusedField, equals: .name)
                        .accessibilityIdentifier(SelectA11yIdentifiers.profileName)
                }
                .onTapGesture { focusedField = .name }
                .selectKeepsKeyboard()
                SelectDivider()
                ProfileFieldRow(title: SL10n.screenSelectProfileNick, isError: context.viewState.isNickTaken) {
                    TextField(SL10n.screenSelectProfileNick, text: $context.nickText, prompt: prompt("@nick"))
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .nick)
                        .accessibilityIdentifier(SelectA11yIdentifiers.profileNick)
                        .onChange(of: context.nick) { context.send(viewAction: .nickChanged) }
                }
                .onTapGesture { focusedField = .nick }
                .selectKeepsKeyboard()
                if context.viewState.isNickTaken {
                    SelectDivider()
                    errorText(SL10n.screenSelectProfileErrorNickTaken)
                        .id(ErrorField.nick)
                }
                SelectDivider()
                Button {
                    context.isCityPickerPresented = true
                } label: {
                    ProfileFieldRow(title: SL10n.screenSelectProfileCity) {
                        HStack(spacing: Spacing.s4) {
                            Text(context.viewState.city?.name ?? SL10n.screenSelectProfileCity)
                            SelectIconView(.caretRight, size: 16)
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(SelectA11yIdentifiers.profileCity)
                SelectDivider()
                Button {
                    context.isBirthDatePickerPresented = true
                } label: {
                    ProfileFieldRow(title: SL10n.screenSelectProfileBirthDate, isError: context.viewState.isUnderage) {
                        Text(context.birthDate?.displayString ?? SL10n.screenSelectProfileBirthDate)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(SelectA11yIdentifiers.profileBirthDate)
                if context.viewState.isUnderage {
                    SelectDivider()
                    errorText(SL10n.screenSelectProfileErrorUnderage)
                        .accessibilityIdentifier(SelectA11yIdentifiers.profileUnderage)
                        .id(ErrorField.birthDate)
                }
            }
            .selectCard()
            
            Text(SL10n.screenSelectProfileCityFootnote)
                .font(.select.caption)
                .foregroundStyle(.select.textSecondary)
                .padding(.horizontal, Spacing.s16)
        }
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
        VStack(alignment: .leading, spacing: Spacing.s16) {
            Toggle(isOn: $context.acceptsTerms) {
                Text(termsText)
                    .tint(.select.accent)
            }
            .accessibilityIdentifier(SelectA11yIdentifiers.profileTerms)
            Toggle(SL10n.screenSelectProfilePersonalDataConsent, isOn: $context.acceptsPersonalData)
                .accessibilityIdentifier(SelectA11yIdentifiers.profilePersonalData)
        }
        .toggleStyle(.selectCheckbox)
    }
    
    private var termsText: AttributedString {
        let markdown = SL10n.screenSelectProfileTermsConsent(context.viewState.termsURL.absoluteString)
        var text = (try? AttributedString(markdown: markdown)) ?? AttributedString(markdown)
        for run in text.runs where run.link != nil {
            text[run.range].font = .select.bodySecondaryMedium
        }
        return text
    }
    
    private func prompt(_ text: String) -> Text {
        Text(text).foregroundStyle(.select.textSecondary)
    }
    
    private func errorText(_ text: String) -> some View {
        Text(text)
            .font(.select.caption)
            .foregroundStyle(.select.danger)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s12)
    }
    
    private var cityPicker: some View {
        SelectBottomSheet(title: SL10n.screenSelectProfileCity, titleFont: .select.titleSection, horizontalPadding: Spacing.s16) {
            VStack(spacing: 0) {
                ForEach(context.viewState.cities, id: \.id) { city in
                    SelectListRow(title: city.name, accessory: .radio(isSelected: city.id == context.cityID), minHeight: 48) {
                        context.cityID = city.id
                        context.isCityPickerPresented = false
                    }
                }
            }
            .selectCard()
        }
        .overlay(alignment: .topTrailing) {
            Button {
                context.isCityPickerPresented = false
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

/// A field of the profile card: the title and its value, the value below at accessibility sizes, where both don't fit in one line.
private struct ProfileFieldRow<Value: View>: View {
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

/// The birth date wheel sheet (Figma «Профиль: дата рождения», 1:5625).
private struct SelectBirthDatePicker: View {
    @Binding var birthDate: SelectCalendarDate?
    let today: SelectCalendarDate
    @State private var date: Date
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    init(birthDate: Binding<SelectCalendarDate?>, today: SelectCalendarDate) {
        _birthDate = birthDate
        self.today = today
        _date = State(initialValue: (birthDate.wrappedValue ?? SelectCalendarDate(year: today.year - 25, month: 1, day: 1)).date())
    }
    
    var body: some View {
        SelectBottomSheet(title: SL10n.screenSelectProfileBirthDate, isCentered: true, titleFont: .select.bodyEmphasis) {
            VStack(spacing: Spacing.s24) {
                DatePicker(SL10n.screenSelectProfileBirthDate, selection: $date, in: ...today.date(), displayedComponents: .date)
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                VStack(spacing: Spacing.s8) {
                    Button(SL10n.actionSelectDone) {
                        birthDate = SelectCalendarDate(date)
                        dismiss()
                    }
                    .buttonStyle(.select(fillsWidth: true))
                    .accessibilityIdentifier(SelectA11yIdentifiers.profileBirthDateDone)
                    // Next to the title there's no place for it at accessibility sizes.
                    if dynamicTypeSize.isAccessibilitySize {
                        Button(SL10n.actionSelectCancel) { dismiss() }
                            .buttonStyle(.select(.secondary, fillsWidth: true))
                    }
                }
            }
            .padding(.top, Spacing.s4)
        }
        .overlay(alignment: .topLeading) {
            if !dynamicTypeSize.isAccessibilitySize {
                Button { dismiss() } label: {
                    Text(SL10n.actionSelectCancel)
                        .font(.select.body)
                        .foregroundStyle(.select.textSecondary)
                        .contentShape(Rectangle().inset(by: -Spacing.s10))
                }
                .buttonStyle(.plain)
                .padding(.leading, Spacing.s20)
                // On the line of the title, below the handle.
                .padding(.top, Spacing.s14 + Spacing.s16)
            }
        }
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
