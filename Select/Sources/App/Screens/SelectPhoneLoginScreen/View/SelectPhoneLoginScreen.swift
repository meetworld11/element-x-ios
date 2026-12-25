//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Sign-in by phone number.
struct SelectPhoneLoginScreen: View {
    @Bindable var context: SelectPhoneLoginScreenViewModel.Context
    @FocusState private var isNumberFocused: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s24) {
                header
                phoneField
                // At accessibility sizes the footer would take half the screen, so it scrolls with the content.
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(spacing: Spacing.s12) { footer }
                }
            }
            .padding(.horizontal, Spacing.s24)
            // Without the logo at accessibility sizes, so that the error under the field stays on the first screen.
            .padding(.top, dynamicTypeSize.isAccessibilitySize ? Spacing.s8 : Spacing.s32)
            .padding(.bottom, Spacing.s24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .selectBottomBar(isPresented: !dynamicTypeSize.isAccessibilitySize, background: .select.bgScreen) { footer }
        .background(Color.select.bgScreen)
        .toolbarVisibility(.hidden, for: .navigationBar)
        .selectSheet(isPresented: $context.isCountryPickerPresented, height: .fixed(608), background: .select.bgGrouped) {
            SelectCountryPicker(context: context)
        }
        .alert(item: $context.alertInfo)
    }
    
    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.s8) {
            // A decoration: at accessibility sizes its place goes to the error under the field.
            if !dynamicTypeSize.isAccessibilitySize {
                Image(decorative: "SelectLogo")
                    .resizable()
                    .renderingMode(.template)
                    .foregroundStyle(.select.textOnImage)
                    .frame(width: 64, height: 64)
                    .background(.select.tintGreen, in: RoundedRectangle(cornerRadius: Radius.inputCompact, style: .continuous))
                    .padding(.bottom, Spacing.s10)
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
            // One layout switched in place, so the number field keeps its focus when the text size changes.
            let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s8)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
            layout {
                countryButton
                if !dynamicTypeSize.isAccessibilitySize {
                    Rectangle()
                        .fill(.select.borderDivider)
                        .frame(width: 1, height: 26)
                        .accessibilityHidden(true)
                }
                TextField(SL10n.screenSelectLoginPhoneLabel,
                          text: $context.nationalNumber,
                          prompt: Text(context.viewState.numberExample).foregroundStyle(.select.textSecondary))
                    .font(.select.titleSection.weight(.regular))
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)
                    .focused($isNumberFocused)
                    // Unlike the country button, a disabled field doesn't fade by itself.
                    .opacity(context.viewState.isLoading ? 0.6 : 1)
                    .accessibilityIdentifier(SelectA11yIdentifiers.loginPhoneField)
                    .onChange(of: context.nationalNumber) { context.send(viewAction: .numberChanged) }
            }
            .selectInputField(isFocused: isNumberFocused, hasError: context.viewState.error != nil)
            // The field is shorter than its background.
            .onTapGesture { isNumberFocused = true }
            .disabled(context.viewState.isLoading)
            
            hint
                .padding(.horizontal, Spacing.s4)
        }
        .selectAnnouncesError(context.viewState.error?.message)
    }
    
    private var countryButton: some View {
        Button {
            context.isCountryPickerPresented = true
        } label: {
            HStack(spacing: Spacing.s4) {
                Text("+\(context.country.dialCode)")
                    .font(.select.titleSection)
                SelectIconView(.caretDown, size: 16)
            }
            .foregroundStyle(.select.textPrimary)
            .contentShape(Rectangle().inset(by: -Spacing.s10))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(SL10n.screenSelectLoginCountryA11y(context.country.name, context.country.dialCode))
        .accessibilityIdentifier(SelectA11yIdentifiers.loginCountryButton)
    }
    
    @ViewBuilder
    private var hint: some View {
        if let error = context.viewState.error {
            Text(error.message)
                .font(.select.captionMedium)
                .foregroundStyle(.select.danger)
                .accessibilityIdentifier(SelectA11yIdentifiers.loginError)
        } else {
            Text(SL10n.screenSelectLoginWhatsappHint)
                .font(.select.caption)
                .foregroundStyle(.select.textSecondary)
        }
    }
    
    @ViewBuilder
    private var footer: some View {
        let isLoading = context.viewState.isLoading
        Button {
            isNumberFocused = false
            context.send(viewAction: .requestCode)
        } label: {
            // Only the spinner while the code is on its way; the hidden text keeps the height of the button.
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
    
    private var termsText: AttributedString {
        let markdown = SL10n.screenSelectLoginTerms(context.viewState.termsURL.absoluteString)
        var text = (try? AttributedString(markdown: markdown)) ?? AttributedString(markdown)
        for run in text.runs where run.link != nil {
            text[run.range].font = .select.captionEmphasis
        }
        return text
    }
}

/// The country code sheet.
private struct SelectCountryPicker: View {
    @Bindable var context: SelectPhoneLoginScreenViewModel.Context
    
    var body: some View {
        ScrollView {
            SelectCardRows(data: context.viewState.countries, id: \.id) { row($0) }
                .padding(.horizontal, Spacing.s16)
                .padding(.bottom, Spacing.s16)
        }
        .scrollDismissesKeyboard(.interactively)
        .selectTopBar(background: .select.bgGrouped) { header }
        .background(Color.select.bgGrouped)
    }
    
    private var header: some View {
        VStack(spacing: Spacing.s16) {
            Capsule(style: .circular)
                .fill(.select.borderDivider)
                .frame(width: 40, height: 6)
                .accessibilityHidden(true)
            
            Text(SL10n.screenSelectLoginCountryTitle)
                .font(.select.bodyEmphasis)
                .foregroundStyle(.select.textPrimary)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity)
                // Clear of the button.
                .padding(.horizontal, Spacing.s32)
                .overlay(alignment: .trailing) { closeButton }
            
            SelectSearchField(prompt: SL10n.screenSelectLoginCountrySearch, text: $context.countrySearch, fill: .select.bgCard)
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.top, Spacing.s8)
        .padding(.bottom, Spacing.s16)
    }
    
    private var closeButton: some View {
        Button {
            context.isCountryPickerPresented = false
        } label: {
            SelectIconView(.x, size: 22)
                .foregroundStyle(.select.accent)
                .contentShape(Rectangle().inset(by: -Spacing.s12))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(SL10n.actionSelectClose)
    }
    
    private func row(_ country: SelectCountry) -> some View {
        let isSelected = country == context.country
        return Button {
            context.send(viewAction: .selectCountry(country))
        } label: {
            HStack(spacing: Spacing.s8) {
                Text(country.name)
                    .font(.select.body)
                    .foregroundStyle(.select.textPrimary)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text("+\(country.dialCode)")
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textSecondary)
                if isSelected {
                    SelectRadioMark(isSelected: true)
                }
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s8)
            .frame(minHeight: 52)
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
