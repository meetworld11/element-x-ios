//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Sign-in by phone number (Figma «Вход по номеру», 1:2; loading 1:5402; not on WhatsApp 1:5435).
struct SelectPhoneLoginScreen: View {
    @Bindable var context: SelectPhoneLoginScreenViewModel.Context
    @FocusState private var isNumberFocused: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                phoneField
                    .padding(.top, Spacing.s32)
                // At accessibility sizes the footer would take half the screen, so it scrolls with the content.
                if dynamicTypeSize.isAccessibilitySize {
                    footer
                        .padding(.top, Spacing.s24)
                }
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.top, Spacing.s32)
            .padding(.bottom, Spacing.s24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !dynamicTypeSize.isAccessibilitySize {
                footer
                    .padding(.horizontal, Spacing.s16)
                    .padding(.bottom, Spacing.s8)
            }
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $context.isCountryPickerPresented) {
            SelectCountryPicker(context: context)
        }
        .alert(item: $context.alertInfo)
    }
    
    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.s12) {
            SelectIconView(.lockKey, size: 32)
                .foregroundStyle(.select.accent)
                .accessibilityHidden(true)
            Text(SL10n.screenSelectLoginTitle)
                .font(.select.titleLarge)
                .foregroundStyle(.select.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(SL10n.screenSelectLoginMessage)
                .font(.select.bodySecondary)
                .foregroundStyle(.select.textSecondary)
        }
    }
    
    private var phoneField: some View {
        VStack(alignment: .leading, spacing: Spacing.s8) {
            Text(SL10n.screenSelectLoginPhoneLabel)
                .font(.select.caption)
                .foregroundStyle(.select.textSecondary)
            
            // One layout switched in place, so the number field keeps its focus when the text size changes.
            let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s8)) : AnyLayout(HStackLayout(spacing: Spacing.s8))
            layout {
                Button {
                    context.isCountryPickerPresented = true
                } label: {
                    HStack(spacing: Spacing.s8) {
                        Text(context.country.flag)
                        Text("+\(context.country.dialCode)")
                        SelectIconView(.caretDown, size: 16)
                            .foregroundStyle(.select.textSecondary)
                    }
                    .selectInputField(isFocused: false, hasError: false)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(SL10n.screenSelectLoginCountryA11y(context.country.name, context.country.dialCode))
                .accessibilityIdentifier(SelectA11yIdentifiers.loginCountryButton)
                
                TextField(SL10n.screenSelectLoginPhoneLabel, text: $context.nationalNumber, prompt: Text(""))
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)
                    .focused($isNumberFocused)
                    .selectInputField(isFocused: isNumberFocused, hasError: context.viewState.error != nil)
                    .accessibilityIdentifier(SelectA11yIdentifiers.loginPhoneField)
                    .onChange(of: context.nationalNumber) { context.send(viewAction: .numberChanged) }
            }
            .disabled(context.viewState.isLoading)
            
            hint
        }
    }
    
    @ViewBuilder
    private var hint: some View {
        if let error = context.viewState.error {
            Label {
                Text(error.message)
            } icon: {
                SelectIconView(.warningCircle, size: 16)
            }
            .font(.select.caption)
            .foregroundStyle(.select.danger)
            .accessibilityIdentifier(SelectA11yIdentifiers.loginError)
        } else {
            Label {
                Text(SL10n.screenSelectLoginWhatsappHint)
            } icon: {
                SelectIconView(.whatsappLogo, size: 16)
                    .foregroundStyle(.select.accent)
            }
            .font(.select.caption)
            .foregroundStyle(.select.textSecondary)
        }
    }
    
    private var footer: some View {
        VStack(spacing: Spacing.s16) {
            Button(SL10n.actionSelectGetCode) {
                isNumberFocused = false
                context.send(viewAction: .requestCode)
            }
            .buttonStyle(.select(isLoading: context.viewState.isLoading, fillsWidth: true))
            .disabled(!context.viewState.canRequestCode)
            .accessibilityIdentifier(SelectA11yIdentifiers.loginRequestCode)
            
            Text(termsText)
                .font(.select.caption)
                .foregroundStyle(.select.textSecondary)
                .multilineTextAlignment(.center)
                .tint(.select.accent)
                .frame(maxWidth: .infinity)
        }
    }
    
    private var termsText: AttributedString {
        var text = AttributedString(SL10n.screenSelectLoginTerms(SL10n.screenSelectLoginTermsLink))
        if let range = text.range(of: SL10n.screenSelectLoginTermsLink) {
            text[range].link = context.viewState.termsURL
        }
        return text
    }
}

/// The country code sheet (Figma «Вход: выбор страны», 1:5312).
private struct SelectCountryPicker: View {
    @Bindable var context: SelectPhoneLoginScreenViewModel.Context
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s12) {
            HStack(spacing: Spacing.s12) {
                Text(SL10n.screenSelectLoginCountryTitle)
                    .font(.select.titleSection)
                    .foregroundStyle(.select.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button {
                    context.isCountryPickerPresented = false
                } label: {
                    SelectIconView(.x, size: 24)
                        .foregroundStyle(.select.textSecondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(SL10n.actionSelectClose)
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.top, Spacing.s24)
            
            SelectSearchField(prompt: SL10n.screenSelectLoginCountrySearch, text: $context.countrySearch)
                .padding(.horizontal, Spacing.s16)
            
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(context.viewState.countries) { country in
                        row(country)
                    }
                }
            }
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationCornerRadius(Radius.sheet)
        .presentationDragIndicator(.visible)
    }
    
    private func row(_ country: SelectCountry) -> some View {
        let isSelected = country == context.country
        return Button {
            context.send(viewAction: .selectCountry(country))
        } label: {
            HStack(spacing: Spacing.s8) {
                Text(country.name)
                    .font(isSelected ? .select.bodyEmphasis : .select.body)
                    .foregroundStyle(.select.textPrimary)
                Text("+\(country.dialCode)")
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textSecondary)
                Spacer()
                if isSelected {
                    SelectIconView(.check, size: 20)
                        .foregroundStyle(.select.accent)
                }
            }
            .padding(.horizontal, Spacing.s16)
            .frame(minHeight: 52)
            .background(isSelected ? Color.select.bgSecondary : .clear)
            .overlay(alignment: .bottom) {
                Rectangle().fill(.select.borderDivider).frame(height: 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Previews

struct SelectPhoneLoginScreen_Previews: PreviewProvider, TestablePreview {
    static let termsURL: URL = "https://select.test/terms"
    static let initialViewModel = makeViewModel(number: "")
    static let filledViewModel = makeViewModel(number: "9161234567")
    static let loadingViewModel = makeViewModel(number: "9161234567", isLoading: true)
    static let notOnWhatsAppViewModel = makeViewModel(number: "", error: .notOnWhatsApp)
    
    static var previews: some View {
        NavigationStack { SelectPhoneLoginScreen(context: initialViewModel.context) }
            .previewDisplayName("Empty")
        NavigationStack { SelectPhoneLoginScreen(context: filledViewModel.context) }
            .previewDisplayName("Filled")
        NavigationStack { SelectPhoneLoginScreen(context: loadingViewModel.context) }
            .previewDisplayName("Loading")
        NavigationStack { SelectPhoneLoginScreen(context: notOnWhatsAppViewModel.context) }
            .previewDisplayName("Not on WhatsApp")
        SelectCountryPicker(context: filledViewModel.context)
            .previewDisplayName("Country picker")
    }
    
    static func makeViewModel(number: String, isLoading: Bool = false, error: SelectPhoneLoginScreenError? = nil) -> SelectPhoneLoginScreenViewModel {
        let viewModel = SelectPhoneLoginScreenViewModel(apiClient: SelectAPIClientMock(.existingUser), termsURL: termsURL)
        viewModel.context.nationalNumber = SelectPhoneNumber.format(number, country: .russia)
        viewModel.state.isLoading = isLoading
        viewModel.state.error = error
        return viewModel
    }
}
