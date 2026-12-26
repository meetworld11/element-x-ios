//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The WhatsApp code at sign-in.
struct SelectOTPScreen: View {
    @Bindable var context: SelectOTPScreenViewModel.Context
    let onBack: () -> Void
    
    var body: some View {
        SelectCodeEntry(title: SL10n.screenSelectOtpTitle,
                        message: message,
                        code: $context.code,
                        errorMessage: context.viewState.error?.message,
                        isVerifying: context.viewState.isVerifying,
                        resendCountdown: context.viewState.resendCountdown > 0 ? context.viewState.resendCountdownString : nil,
                        fieldIdentifier: SelectA11yIdentifiers.otpCodeField,
                        errorIdentifier: SelectA11yIdentifiers.otpError) {
            context.send(viewAction: .resend)
        }
        .onChange(of: context.code) { context.send(viewAction: .codeChanged) }
        .selectTopBar(background: .select.bgScreen) { backButton }
        .toolbarVisibility(.hidden, for: .navigationBar)
        // Turns the back swipe off too.
        .navigationBarBackButtonHidden(context.viewState.isVerifying)
        .alert(item: $context.alertInfo)
    }
    
    private var backButton: some View {
        Button(action: onBack) {
            SelectIconView(.caretLeft)
                .foregroundStyle(.select.accent)
                .frame(width: 44, height: 44)
                .contentShape(Circle())
                .selectGlass(in: Circle(), isInteractive: true)
                // As tall as the bar, whatever the text size.
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        }
        .buttonStyle(.plain)
        // The check goes on without the screen, and its result would be lost.
        .disabled(context.viewState.isVerifying)
        .accessibilityLabel(SL10n.a11yBack)
        .padding(.horizontal, Spacing.s16)
        .padding(.bottom, Spacing.s8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var message: AttributedString {
        let phone = context.viewState.phoneDisplayString.selectNonBreaking
        var text = AttributedString(SL10n.screenSelectOtpMessage(phone))
        if let range = text.range(of: phone) {
            text[range].foregroundColor = .select.textPrimary
        }
        return text
    }
}

/// A screen with a WhatsApp code to type: at sign-in and before the dangerous actions.
struct SelectCodeEntry: View {
    @FocusState private var isCodeFocused: Bool
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let title: String
    let message: AttributedString
    @Binding var code: String
    let errorMessage: String?
    let isVerifying: Bool
    /// The time before another code may be requested; `nil` shows the button that sends it.
    let resendCountdown: String?
    let fieldIdentifier: String
    let errorIdentifier: String
    let onResend: () -> Void
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s24) {
                VStack(alignment: .leading, spacing: Spacing.s8) {
                    Text(title)
                        .font(.select.titleLarge)
                        .foregroundStyle(.select.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(message)
                        .font(.select.body)
                        .foregroundStyle(.select.textSecondary)
                }
                VStack(alignment: .leading, spacing: Spacing.s14) {
                    codeField
                    resend
                }
                // Pinned, the button would cover the code at accessibility sizes.
                if dynamicTypeSize.isAccessibilitySize {
                    openWhatsAppButton
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Spacing.s24)
            .padding(.bottom, Spacing.s24)
            .selectAnimation(errorMessage)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .selectBottomBar(isPresented: !dynamicTypeSize.isAccessibilitySize, background: .select.bgScreen) { openWhatsAppButton }
        .background(Color.select.bgScreen)
        .onAppear { isCodeFocused = true }
        .onChange(of: isVerifying) { _, isVerifying in
            // The field is disabled while the code is checked; a wrong code is typed again right away.
            if !isVerifying {
                isCodeFocused = true
            }
        }
    }
    
    @ViewBuilder
    private var codeField: some View {
        SelectCodeField(code: $code,
                        hasError: errorMessage != nil,
                        isFocused: $isCodeFocused,
                        accessibilityLabel: SL10n.screenSelectOtpCodeA11y,
                        accessibilityIdentifier: fieldIdentifier)
            .disabled(isVerifying)
            .selectKeepsKeyboard()
            .selectAnnouncesError(errorMessage)
        
        if let errorMessage {
            Text(errorMessage)
                .font(.select.bodySecondaryMedium)
                .foregroundStyle(.select.danger)
                .accessibilityIdentifier(errorIdentifier)
        }
    }
    
    @ViewBuilder
    private var resend: some View {
        if let resendCountdown {
            Text(SL10n.screenSelectOtpResendIn(resendCountdown))
                .font(.select.bodySecondary)
                .foregroundStyle(.select.textSecondary)
                .accessibilityIdentifier(SelectA11yIdentifiers.otpResendCountdown)
        } else {
            Button(action: onResend) {
                Text(SL10n.actionSelectResendCode)
                    .font(.select.bodySecondaryEmphasis)
                    .foregroundStyle(.select.accent)
                    .multilineTextAlignment(.leading)
                    // 44 pt to tap without a taller line.
                    .contentShape(Rectangle().inset(by: -Spacing.s12))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(SelectA11yIdentifiers.otpResend)
        }
    }
    
    private var openWhatsAppButton: some View {
        Button {
            openURL("whatsapp://")
        } label: {
            Label { Text(SL10n.actionSelectOpenWhatsapp) } icon: { SelectIconView(.whatsappLogo, size: 20) }
        }
        .buttonStyle(.select(.secondary, size: .medium, fillsWidth: true))
    }
}

extension String {
    /// The same text on one line, for a phone number inside a sentence.
    var selectNonBreaking: String {
        replacing(" ", with: "\u{00A0}").replacing("-", with: "\u{2011}")
    }
}

// MARK: - Previews

struct SelectOTPScreen_Previews: PreviewProvider, TestablePreview {
    static let viewModel = makeViewModel()
    static let invalidCodeViewModel = makeViewModel(code: "481097", error: .invalidCode)
    static let resendViewModel = makeViewModel(resendAfter: 0)
    
    static var previews: some View {
        NavigationStack { SelectOTPScreen(context: viewModel.context) { } }
            .previewDisplayName("Countdown")
        NavigationStack { SelectOTPScreen(context: invalidCodeViewModel.context) { } }
            .previewDisplayName("Invalid code")
        NavigationStack { SelectOTPScreen(context: resendViewModel.context) { } }
            .previewDisplayName("Resend")
    }
    
    static func makeViewModel(code: String = "", error: SelectOTPScreenError? = nil, resendAfter: Int = 45) -> SelectOTPScreenViewModel {
        let viewModel = SelectOTPScreenViewModel(phoneNumber: SelectPhoneNumber(country: .russia, nationalNumber: "9161234567"),
                                                 challenge: SelectOTPChallenge(requestID: "request", resendAfter: resendAfter),
                                                 apiClient: SelectAPIClientMock(.existingUser),
                                                 sessionLoginService: SelectSessionLoginServiceMock(),
                                                 tick: nil)
        viewModel.state.bindings.code = code
        viewModel.state.error = error
        return viewModel
    }
}
