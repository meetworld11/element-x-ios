//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The WhatsApp code (Figma «Ввод кода», 1:36).
struct SelectOTPScreen: View {
    @Bindable var context: SelectOTPScreenViewModel.Context
    let onBack: () -> Void
    @FocusState private var isCodeFocused: Bool
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Button(action: onBack) {
                    SelectIconView(.caretLeft, size: 24)
                        .foregroundStyle(.select.accent)
                        .frame(width: 44, height: 44, alignment: .leading)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(SL10n.a11yBack)
                
                VStack(alignment: .leading, spacing: Spacing.s24) {
                    header
                    Button {
                        openURL("whatsapp://")
                    } label: {
                        Label {
                            Text(SL10n.actionSelectOpenWhatsapp)
                        } icon: {
                            SelectIconView(.whatsappLogo, size: 20)
                        }
                    }
                    .buttonStyle(.select(.secondary, fillsWidth: true))
                    
                    codeField
                    resend
                }
                .padding(.top, Spacing.s8)
                
                // At accessibility sizes the help would take half the screen, so it scrolls with the content.
                if dynamicTypeSize.isAccessibilitySize {
                    help
                        .padding(.top, Spacing.s24)
                }
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.bottom, Spacing.s24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !dynamicTypeSize.isAccessibilitySize {
                help
                    .padding(.horizontal, Spacing.s16)
                    .padding(.bottom, Spacing.s8)
            }
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .alert(item: $context.alertInfo)
        .onAppear { isCodeFocused = true }
        .onChange(of: context.viewState.isVerifying) { _, isVerifying in
            // The field is disabled while the code is checked; a wrong code is typed again right away.
            if !isVerifying {
                isCodeFocused = true
            }
        }
    }
    
    private var help: some View {
        Text(SL10n.screenSelectOtpHelp)
            .font(.select.caption)
            .foregroundStyle(.select.textSecondary)
            .padding(Spacing.s12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.select.bgSecondary, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }
    
    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.s8) {
            Text(SL10n.screenSelectOtpTitle)
                .font(.select.titleLarge)
                .foregroundStyle(.select.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(subtitle)
                .font(.select.bodySecondary)
                .foregroundStyle(.select.textSecondary)
        }
    }
    
    private var subtitle: AttributedString {
        let phone = context.viewState.phoneDisplayString
        var text = AttributedString(SL10n.screenSelectOtpMessage(phone))
        if let range = text.range(of: phone) {
            text[range].foregroundColor = .select.textPrimary
            text[range].font = .select.bodySecondaryEmphasis
        }
        return text
    }
    
    private var codeField: some View {
        VStack(alignment: .leading, spacing: Spacing.s12) {
            SelectCodeField(code: $context.code,
                            hasError: context.viewState.error != nil,
                            isFocused: $isCodeFocused,
                            accessibilityLabel: SL10n.screenSelectOtpCodeA11y,
                            accessibilityIdentifier: SelectA11yIdentifiers.otpCodeField)
                .onChange(of: context.code) { context.send(viewAction: .codeChanged) }
                .disabled(context.viewState.isVerifying)
            
            if let error = context.viewState.error {
                Text(error.message)
                    .font(.select.bodySecondaryEmphasis)
                    .foregroundStyle(.select.danger)
                    .accessibilityIdentifier(SelectA11yIdentifiers.otpError)
            }
        }
    }
    
    @ViewBuilder
    private var resend: some View {
        if context.viewState.resendCountdown > 0 {
            Text(SL10n.screenSelectOtpResendIn(context.viewState.resendCountdownString))
                .font(.select.bodySecondary)
                .foregroundStyle(.select.textSecondary)
                .accessibilityIdentifier(SelectA11yIdentifiers.otpResendCountdown)
        } else {
            Button(SL10n.actionSelectResendCode) {
                context.send(viewAction: .resend)
            }
            .buttonStyle(.select(.text))
            .accessibilityIdentifier(SelectA11yIdentifiers.otpResend)
        }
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
