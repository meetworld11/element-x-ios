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
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    var body: some View {
        SelectTitledLayout(title: context.viewState.title,
                           message: context.viewState.message,
                           horizontalPadding: Spacing.s24,
                           topPadding: 0,
                           contentSpacing: Spacing.s24) {
            // At accessibility sizes an error under the button and the boxes wouldn't be seen, so the code comes first.
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: Spacing.s24) {
                    codeEntry
                    resend
                    openWhatsAppButton
                }
            } else {
                VStack(alignment: .leading, spacing: Spacing.s32) {
                    openWhatsAppButton
                        .padding(.bottom, Spacing.s8)
                    codeEntry
                    resend
                }
            }
        } buttons: {
            EmptyView()
        }
        .selectAnnouncesError(context.viewState.error?.message)
        .alert(item: $context.alertInfo)
        .task { context.send(viewAction: .appeared) }
        .onAppear { isCodeFocused = true }
        .onChange(of: context.viewState.isVerifying) { _, isVerifying in
            if !isVerifying {
                isCodeFocused = true
            }
        }
    }
    
    private var openWhatsAppButton: some View {
        Button {
            openURL("whatsapp://")
        } label: {
            Label { Text(SL10n.actionSelectOpenWhatsapp) } icon: { SelectIconView(.whatsappLogo, size: 20).foregroundStyle(.select.accent) }
        }
        .buttonStyle(.select(.secondary, size: .medium, fillsWidth: true))
    }
    
    private var codeEntry: some View {
        VStack(alignment: .leading, spacing: Spacing.s16) {
            SelectCodeField(code: $context.code,
                            hasError: context.viewState.error != nil,
                            isFocused: $isCodeFocused,
                            accessibilityLabel: SL10n.screenSelectOtpCodeA11y,
                            accessibilityIdentifier: SelectA11yIdentifiers.reauthCodeField)
                .disabled(context.viewState.isVerifying)
                .onChange(of: context.code) { context.send(viewAction: .codeChanged) }
            // The room for two lines is always there, so the countdown doesn't jump when an error appears.
            VStack(spacing: 0) {
                if let error = context.viewState.error {
                    Text(error.message)
                        .font(.select.bodySecondaryMedium)
                        .foregroundStyle(.select.danger)
                        .accessibilityIdentifier(SelectA11yIdentifiers.reauthError)
                }
            }
            .frame(minHeight: dynamicTypeSize.isAccessibilitySize ? 0 : 40, alignment: .top)
        }
    }
    
    @ViewBuilder
    private var resend: some View {
        if context.viewState.resendCountdown > 0 {
            Text(SL10n.screenSelectOtpResendIn(context.viewState.resendCountdownString))
                .font(.select.bodySecondary)
                .foregroundStyle(.select.textSecondary)
        } else {
            SelectResendCodeButton { context.send(viewAction: .resend) }
        }
    }
}

// MARK: - Previews

struct SelectReauthCodeScreen_Previews: PreviewProvider, TestablePreview {
    static let resetViewModel = makeViewModel(purpose: .resetKeys)
    static let resendViewModel = makeViewModel(purpose: .resetKeys, code: "", resendCountdown: 0)
    static let deleteViewModel = makeViewModel(purpose: .deleteAccount)
    static let wrongCodeViewModel = makeViewModel(purpose: .deleteAccount, error: .invalidCode)
    
    static var previews: some View {
        NavigationStack { SelectReauthCodeScreen(context: resetViewModel.context) }
            .snapshotPreferences(expect: resetViewModel.context.observe(\.viewState.phoneDisplayString).map { $0 != nil })
            .previewDisplayName("Reset keys")
        NavigationStack { SelectReauthCodeScreen(context: resendViewModel.context) }
            .snapshotPreferences(expect: resendViewModel.context.observe(\.viewState.phoneDisplayString).map { $0 != nil })
            .previewDisplayName("Reset keys, resend")
        NavigationStack { SelectReauthCodeScreen(context: deleteViewModel.context) }
            .snapshotPreferences(expect: deleteViewModel.context.observe(\.viewState.phoneDisplayString).map { $0 != nil })
            .previewDisplayName("Delete account")
        NavigationStack { SelectReauthCodeScreen(context: wrongCodeViewModel.context) }
            .snapshotPreferences(expect: wrongCodeViewModel.context.observe(\.viewState.phoneDisplayString).map { $0 != nil })
            .previewDisplayName("Delete account, wrong code")
    }
    
    static func makeViewModel(purpose: SelectReauthPurpose,
                              code: String = "481097",
                              error: SelectOTPScreenError? = nil,
                              resendCountdown: Int = 45) -> SelectReauthCodeScreenViewModel {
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
        viewModel.state.bindings.code = code
        viewModel.state.error = error
        // The snapshots wait for the number, and it loads once the screen is shown.
        viewModel.context.send(viewAction: .appeared)
        viewModel.state.resendCountdown = resendCountdown
        return viewModel
    }
}
