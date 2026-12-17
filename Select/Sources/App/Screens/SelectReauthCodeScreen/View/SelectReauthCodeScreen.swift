//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A WhatsApp code confirming the signed-in user (Figma «Сброс ключей: код из WhatsApp» 2041:84,
/// «Удаление аккаунта: код из WhatsApp» 2041:117).
struct SelectReauthCodeScreen: View {
    @Bindable var context: SelectReauthCodeScreenViewModel.Context
    @FocusState private var isCodeFocused: Bool
    @Environment(\.openURL) private var openURL
    
    var body: some View {
        SelectTitledLayout(title: context.viewState.title, message: context.viewState.message) {
            VStack(alignment: .leading, spacing: Spacing.s24) {
                Button {
                    openURL("whatsapp://")
                } label: {
                    Label { Text(SL10n.actionSelectOpenWhatsapp) } icon: { SelectIconView(.whatsappLogo, size: 20).foregroundStyle(.select.accent) }
                }
                .buttonStyle(.select(.secondary, fillsWidth: true))
                
                VStack(alignment: .leading, spacing: Spacing.s12) {
                    SelectCodeField(code: $context.code,
                                    hasError: context.viewState.error != nil,
                                    isFocused: $isCodeFocused,
                                    accessibilityLabel: SL10n.screenSelectOtpCodeA11y,
                                    accessibilityIdentifier: SelectA11yIdentifiers.reauthCodeField)
                        .disabled(context.viewState.isVerifying)
                        .onChange(of: context.code) { context.send(viewAction: .codeChanged) }
                    if let error = context.viewState.error {
                        Text(error.message)
                            .font(.select.bodySecondaryEmphasis)
                            .foregroundStyle(.select.danger)
                            .accessibilityIdentifier(SelectA11yIdentifiers.reauthError)
                    }
                }
                
                if context.viewState.resendCountdown > 0 {
                    Text(SL10n.screenSelectOtpResendIn(context.viewState.resendCountdownString))
                        .font(.select.bodySecondary)
                        .foregroundStyle(.select.textSecondary)
                } else {
                    Button(SL10n.actionSelectResendCode) {
                        context.send(viewAction: .resend)
                    }
                    .buttonStyle(.select(.text))
                }
            }
        } buttons: {
            EmptyView()
        }
        .alert(item: $context.alertInfo)
        .onAppear { isCodeFocused = true }
        .onChange(of: context.viewState.isVerifying) { _, isVerifying in
            if !isVerifying {
                isCodeFocused = true
            }
        }
    }
}

// MARK: - Previews

struct SelectReauthCodeScreen_Previews: PreviewProvider, TestablePreview {
    static let resetViewModel = makeViewModel(purpose: .resetKeys)
    static let deleteViewModel = makeViewModel(purpose: .deleteAccount)
    static let wrongCodeViewModel = makeViewModel(purpose: .deleteAccount, error: .invalidCode)
    
    static var previews: some View {
        NavigationStack { SelectReauthCodeScreen(context: resetViewModel.context) }
            .snapshotPreferences(expect: resetViewModel.context.observe(\.viewState.phoneDisplayString).map { $0 != nil })
            .previewDisplayName("Reset keys")
        NavigationStack { SelectReauthCodeScreen(context: deleteViewModel.context) }
            .snapshotPreferences(expect: deleteViewModel.context.observe(\.viewState.phoneDisplayString).map { $0 != nil })
            .previewDisplayName("Delete account")
        NavigationStack { SelectReauthCodeScreen(context: wrongCodeViewModel.context) }
            .snapshotPreferences(expect: wrongCodeViewModel.context.observe(\.viewState.phoneDisplayString).map { $0 != nil })
            .previewDisplayName("Delete account, wrong code")
    }
    
    static func makeViewModel(purpose: SelectReauthPurpose, error: SelectOTPScreenError? = nil) -> SelectReauthCodeScreenViewModel {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.profileUserIDReturnValue = .success(SelectProfile(userID: "@alice:select.test",
                                                                    phone: "+79161234567",
                                                                    nick: "anna_smirnova",
                                                                    cityID: "moscow",
                                                                    role: .model,
                                                                    status: .active,
                                                                    canMessage: false))
        // A requested code clears the typed one, so the request never finishes.
        apiClient.requestReauthClosure = { await withUnsafeContinuation { _ in } }
        let viewModel = SelectReauthCodeScreenViewModel(purpose: purpose, apiClient: apiClient, userID: "@alice:select.test", tick: nil)
        viewModel.state.bindings.code = "481097"
        viewModel.state.error = error
        viewModel.state.resendCountdown = 45
        return viewModel
    }
}
