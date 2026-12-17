//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import PhotosUI
import SwiftUI

/// «Ваш профиль» at registration (Figma 1:70; empty 1:5507, under 18 1:5467, birth date 1:5625).
///
/// The birth date sheet has no preview: the system wheel doesn't snapshot the same twice; `registrationUnder18` covers it.
struct SelectRegistrationProfileScreen: View {
    @Bindable var context: SelectRegistrationProfileScreenViewModel.Context
    @State private var photoItem: PhotosPickerItem?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { scrollView in
                ScrollView {
                    VStack(alignment: .leading, spacing: Spacing.s16) {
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
                    .padding(.horizontal, Spacing.s16)
                    .padding(.top, Spacing.s16)
                    .padding(.bottom, dynamicTypeSize.isAccessibilitySize ? Spacing.s16 : 0)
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
                    .padding(.horizontal, Spacing.s16)
                    .padding(.bottom, Spacing.s8)
            }
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $context.isCityPickerPresented) { cityPicker }
        .sheet(isPresented: $context.isBirthDatePickerPresented) {
            SelectBirthDatePicker(birthDate: $context.birthDate, today: context.viewState.today)
        }
        .alert(item: $context.alertInfo)
        .onChange(of: photoItem) { Task { await loadPhoto() } }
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
        PhotosPicker(selection: $photoItem, matching: .images) {
            Group {
                if let data = context.avatar, let image = UIImage(data: data) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    SelectIconView(.camera, size: 28)
                        .foregroundStyle(.select.textSecondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.select.bgSecondary)
                }
            }
            .frame(width: 88, height: 88)
            .clipShape(RoundedRectangle(cornerRadius: Radius.avatarSmall, style: .continuous))
            .overlay(alignment: .bottomTrailing) {
                SelectIconView(.camera, size: 16)
                    .foregroundStyle(.select.textOnAccent)
                    .frame(width: 28, height: 28)
                    .background(.select.accent, in: Circle())
                    .overlay(Circle().strokeBorder(Color.select.bgScreen, lineWidth: 2))
                    .offset(x: Spacing.s4, y: Spacing.s4)
            }
        }
        .accessibilityLabel(SL10n.screenSelectProfilePhotoA11y)
    }
    
    private var fields: some View {
        VStack(alignment: .leading, spacing: Spacing.s8) {
            VStack(spacing: 0) {
                row(SL10n.screenSelectProfileName) {
                    TextField(SL10n.screenSelectProfileName, text: $context.displayName)
                        .textContentType(.name)
                        .accessibilityIdentifier(SelectA11yIdentifiers.profileName)
                }
                divider
                row(SL10n.screenSelectProfileNick, isError: context.viewState.isNickTaken) {
                    TextField("@nick", text: $context.nick)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .accessibilityIdentifier(SelectA11yIdentifiers.profileNick)
                        .onChange(of: context.nick) { context.send(viewAction: .nickChanged) }
                }
                if context.viewState.isNickTaken {
                    errorText(SL10n.screenSelectProfileErrorNickTaken)
                        .id(ErrorField.nick)
                }
                divider
                Button {
                    context.isCityPickerPresented = true
                } label: {
                    row(SL10n.screenSelectProfileCity) {
                        HStack(spacing: Spacing.s4) {
                            Text(context.viewState.city?.name ?? SL10n.screenSelectProfileCity)
                                .foregroundStyle(context.viewState.city == nil ? .select.textSecondary : .select.textPrimary)
                            SelectIconView(.caretRight, size: 16)
                                .foregroundStyle(.select.textSecondary)
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(SelectA11yIdentifiers.profileCity)
                divider
                Button {
                    context.isBirthDatePickerPresented = true
                } label: {
                    row(SL10n.screenSelectProfileBirthDate, isError: context.viewState.isUnderage) {
                        Text(context.birthDate?.displayString ?? SL10n.screenSelectProfileBirthDate)
                            .foregroundStyle(birthDateColor)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(SelectA11yIdentifiers.profileBirthDate)
                if context.viewState.isUnderage {
                    errorText(SL10n.screenSelectProfileErrorUnderage)
                        .accessibilityIdentifier(SelectA11yIdentifiers.profileUnderage)
                        .id(ErrorField.birthDate)
                }
            }
            .background(.select.bgCard, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .strokeBorder(Color.select.borderDivider, lineWidth: 1)
            }
            
            Text(SL10n.screenSelectProfileCityFootnote)
                .font(.select.caption)
                .foregroundStyle(.select.textSecondary)
                .padding(.horizontal, Spacing.s12)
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
    
    private var birthDateColor: Color {
        if context.viewState.isUnderage {
            return .select.danger
        }
        return context.birthDate == nil ? .select.textSecondary : .select.textPrimary
    }
    
    private var consents: some View {
        VStack(alignment: .leading, spacing: Spacing.s12) {
            Toggle(isOn: $context.acceptsTerms) {
                Text(termsText)
                    .tint(.select.accent)
            }
            .accessibilityIdentifier(SelectA11yIdentifiers.profileTerms)
            Toggle(SL10n.screenSelectProfilePersonalDataConsent, isOn: $context.acceptsPersonalData)
                .accessibilityIdentifier(SelectA11yIdentifiers.profilePersonalData)
        }
        .toggleStyle(.selectCheckbox)
        .font(.select.bodySecondary)
        .foregroundStyle(.select.textPrimary)
        .padding(.top, Spacing.s8)
    }
    
    private var termsText: AttributedString {
        var text = AttributedString(SL10n.screenSelectProfileTermsConsent(SL10n.screenSelectProfileTermsLink))
        if let range = text.range(of: SL10n.screenSelectProfileTermsLink) {
            text[range].link = context.viewState.termsURL
        }
        return text
    }
    
    private var divider: some View {
        Rectangle()
            .fill(.select.borderDivider)
            .frame(height: 1)
    }
    
    private func row(_ title: String, isError: Bool = false, @ViewBuilder value: () -> some View) -> some View {
        ProfileFieldRow(title: title, isError: isError, value: value)
    }
    
    private func errorText(_ text: String) -> some View {
        Text(text)
            .font(.select.caption)
            .foregroundStyle(.select.danger)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Spacing.s12)
            .padding(.bottom, Spacing.s8)
    }
    
    private var cityPicker: some View {
        NavigationStack {
            List(context.viewState.cities, id: \.id) { city in
                SelectListRow(title: city.name, accessory: .radio(isSelected: city.id == context.cityID)) {
                    context.cityID = city.id
                    context.isCityPickerPresented = false
                }
                .listRowInsets(EdgeInsets())
                .listRowSeparator(.hidden)
            }
            .listStyle(.plain)
            .navigationTitle(SL10n.screenSelectProfileCity)
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
    }
    
    private func loadPhoto() async {
        guard let photoItem, let data = try? await photoItem.loadTransferable(type: Data.self) else { return }
        context.avatar = data
    }
}

/// A field of the profile card: the title and its value, the value below at accessibility sizes, where both don't fit in one line.
private struct ProfileFieldRow<Value: View>: View {
    // Read here, not in the screen: a scroll view's content doesn't follow a change of the screen's environment.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let title: String
    let isError: Bool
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
        .padding(.horizontal, Spacing.s12)
        .padding(.vertical, isStacked ? Spacing.s12 : 0)
        .frame(minHeight: 48)
        .contentShape(Rectangle())
    }
}

/// The birth date wheel sheet (Figma «Профиль: дата рождения», 1:5625).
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
        VStack(spacing: Spacing.s16) {
            HStack(spacing: Spacing.s8) {
                Button(SL10n.actionSelectCancel) { dismiss() }
                    .foregroundStyle(.select.textSecondary)
                Spacer()
                Text(SL10n.screenSelectProfileBirthDate)
                    .font(.select.bodyEmphasis)
                    .foregroundStyle(.select.textPrimary)
                Spacer()
                // Balances the cancel button so the title stays centred.
                Button(SL10n.actionSelectCancel) { }
                    .hidden()
            }
            DatePicker(SL10n.screenSelectProfileBirthDate, selection: $date, in: ...today.date(), displayedComponents: .date)
                .datePickerStyle(.wheel)
                .labelsHidden()
            Button(SL10n.actionSelectDone) {
                birthDate = SelectCalendarDate(date)
                dismiss()
            }
            .buttonStyle(.select(fillsWidth: true))
            .accessibilityIdentifier(SelectA11yIdentifiers.profileBirthDateDone)
        }
        .font(.select.body)
        .padding(Spacing.s16)
        .presentationDetents([.medium])
        .presentationCornerRadius(Radius.sheet)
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
                                                                 apiClient: SelectAPIClientMock(.newUser),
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
