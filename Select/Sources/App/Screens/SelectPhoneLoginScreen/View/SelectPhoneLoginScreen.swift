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
    @State private var isAboveHomeIndicator = true
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                // Closer at accessibility sizes, so that the error under the field stays on the first screen.
                phoneField
                    .padding(.top, dynamicTypeSize.isAccessibilitySize ? Spacing.s24 : Spacing.s32 + Spacing.s16)
                // At accessibility sizes the footer would take half the screen, so it scrolls with the content.
                if dynamicTypeSize.isAccessibilitySize {
                    footer
                        .padding(.top, Spacing.s24)
                }
            }
            .padding(.horizontal, Spacing.s24)
            .padding(.top, Spacing.s8)
            .padding(.bottom, Spacing.s24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !dynamicTypeSize.isAccessibilitySize {
                footer
                    .padding(.horizontal, Spacing.s24)
                    .padding(.bottom, isAboveHomeIndicator ? 0 : Spacing.s16)
            }
        }
        .selectReadHomeIndicator($isAboveHomeIndicator)
        .background(Color.select.bgScreen)
        .toolbarVisibility(.hidden, for: .navigationBar)
        .selectSheet(isPresented: $context.isCountryPickerPresented, height: .fixed(608), background: .select.bgScreen) {
            SelectCountryPicker(context: context)
        }
        .alert(item: $context.alertInfo)
    }
    
    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.s16) {
            // A decoration: at accessibility sizes its place goes to the error under the field.
            if !dynamicTypeSize.isAccessibilitySize {
                Image(decorative: "SelectLogo")
            }
            Text(SL10n.screenSelectLoginTitle)
                .font(.select.titleLarge)
                .foregroundStyle(.select.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(SL10n.screenSelectLoginMessage)
                .font(.select.body)
                .foregroundStyle(.select.textSecondary)
        }
    }
    
    private var phoneField: some View {
        VStack(alignment: .leading, spacing: Spacing.s8) {
            Text(SL10n.screenSelectLoginPhoneLabel)
                .font(.select.captionMedium)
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
                    // The field is shorter than its background.
                    .onTapGesture { isNumberFocused = true }
                    // Unlike the country button, a disabled field doesn't fade by itself.
                    .opacity(context.viewState.isLoading ? 0.6 : 1)
                    .accessibilityIdentifier(SelectA11yIdentifiers.loginPhoneField)
                    .onChange(of: context.nationalNumber) { context.send(viewAction: .numberChanged) }
            }
            .disabled(context.viewState.isLoading)
            
            hint
                .padding(.top, Spacing.s4)
        }
        .selectAnnouncesError(context.viewState.error?.message)
    }
    
    @ViewBuilder
    private var hint: some View {
        if let error = context.viewState.error {
            Label {
                Text(error.message)
            } icon: {
                SelectIconView(.warningCircle, size: 16)
            }
            .font(.select.captionMedium)
            .foregroundStyle(.select.danger)
            .accessibilityIdentifier(SelectA11yIdentifiers.loginError)
        } else {
            Label {
                Text(SL10n.screenSelectLoginWhatsappHint)
            } icon: {
                SelectIconView(.chatCircleText, size: 16)
                    .foregroundStyle(.select.accent)
            }
            .font(.select.captionMedium)
            .foregroundStyle(.select.textSecondary)
        }
    }
    
    private var footer: some View {
        VStack(spacing: Spacing.s16) {
            let isLoading = context.viewState.isLoading
            Button {
                isNumberFocused = false
                context.send(viewAction: .requestCode)
            } label: {
                // Only the spinner while the code is on its way (Figma 1:5402); the hidden text keeps the height of the button.
                Text(SL10n.actionSelectGetCode)
                    .opacity(isLoading ? 0 : 1)
                    .overlay {
                        if isLoading {
                            ProgressView()
                                .controlSize(.small)
                                .tint(.select.textOnAccent)
                        }
                    }
            }
            .buttonStyle(.select(fillsWidth: true))
            .opacity(isLoading ? 0.7 : 1)
            // Loading, the button keeps its colour and ignores the taps.
            .allowsHitTesting(!isLoading)
            .disabled(!isLoading && !context.viewState.canRequestCode)
            .accessibilityLabel(SL10n.actionSelectGetCode)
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
        let markdown = SL10n.screenSelectLoginTerms(context.viewState.termsURL.absoluteString)
        var text = (try? AttributedString(markdown: markdown)) ?? AttributedString(markdown)
        for run in text.runs where run.link != nil {
            text[run.range].font = .select.captionMedium
        }
        return text
    }
}

/// The country code sheet (Figma «Вход: выбор страны», 1:5312).
private struct SelectCountryPicker: View {
    @Bindable var context: SelectPhoneLoginScreenViewModel.Context
    
    var body: some View {
        VStack(spacing: 0) {
            Capsule(style: .circular)
                .fill(.select.borderDivider)
                .frame(width: 40, height: 6)
                .padding(.top, Spacing.s8)
                .padding(.bottom, Spacing.s24)
                .accessibilityHidden(true)
            
            HStack(spacing: Spacing.s12) {
                Text(SL10n.screenSelectLoginCountryTitle)
                    .font(.select.titleSheet)
                    .foregroundStyle(.select.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button {
                    context.isCountryPickerPresented = false
                } label: {
                    SelectIconView(.x, size: 22)
                        .foregroundStyle(.select.textSecondary)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(SL10n.actionSelectClose)
            }
            .padding(.leading, Spacing.s24)
            .padding(.trailing, Spacing.s16)
            
            SelectSearchField(prompt: SL10n.screenSelectLoginCountrySearch,
                              text: $context.countrySearch,
                              minHeight: 48,
                              horizontalPadding: Spacing.s16)
                .padding(.horizontal, Spacing.s24)
                .padding(.vertical, Spacing.s12)
            
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(context.viewState.countries) { country in
                        row(country)
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Color.select.bgScreen)
    }
    
    private func row(_ country: SelectCountry) -> some View {
        let isSelected = country == context.country
        return Button {
            context.send(viewAction: .selectCountry(country))
        } label: {
            HStack(spacing: Spacing.s12) {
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
            .padding(.horizontal, Spacing.s24)
            .frame(minHeight: 56)
            .background(isSelected ? Color.select.accentSubtle : .clear)
            .overlay(alignment: .bottom) {
                if country != context.viewState.countries.last {
                    SelectDivider()
                }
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
    static let notOnWhatsAppViewModel = makeViewModel(number: "9161234567", error: .notOnWhatsApp)
    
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
            // As in the sheet, which has no status bar above.
            .ignoresSafeArea(edges: .top)
            .previewLayout(.fixed(width: 402, height: 640))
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
