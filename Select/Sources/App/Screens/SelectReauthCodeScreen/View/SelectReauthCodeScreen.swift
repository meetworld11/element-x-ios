//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A WhatsApp code confirming the signed-in user before a dangerous action.
struct SelectReauthCodeScreen: View {
    @Bindable var context: SelectReauthCodeScreenViewModel.Context
    
    var body: some View {
        SelectCodeEntry(title: context.viewState.title,
                        message: message,
                        code: $context.code,
                        errorMessage: context.viewState.error?.message,
                        isVerifying: context.viewState.isVerifying,
                        resendCountdown: context.viewState.resendCountdown > 0 ? context.viewState.resendCountdownString : nil,
                        fieldIdentifier: SelectA11yIdentifiers.reauthCodeField,
                        errorIdentifier: SelectA11yIdentifiers.reauthError) {
            context.send(viewAction: .resend)
        }
        .onChange(of: context.code) { context.send(viewAction: .codeChanged) }
        .alert(item: $context.alertInfo)
        .task { context.send(viewAction: .appeared) }
    }
    
    private var message: AttributedString {
        var warning = AttributedString(context.viewState.warning)
        warning.foregroundColor = .select.danger
        return AttributedString(context.viewState.message + " ") + warning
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
