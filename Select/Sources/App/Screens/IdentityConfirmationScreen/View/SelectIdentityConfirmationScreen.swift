//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Replaces the upstream `IdentityConfirmationScreen`.
///
/// The recovery key is mandatory in Select, so there's no skip; losing every way to confirm leads to the reset
/// by a WhatsApp code.
struct SelectIdentityConfirmationScreen: View {
    @Bindable var context: IdentityConfirmationScreenViewModel.Context
    
    var body: some View {
        SelectTitledLayout(title: SL10n.screenSelectIdentityConfirmationTitle,
                           message: SL10n.screenSelectIdentityConfirmationMessage,
                           topPadding: Spacing.s8) {
            if let availableActions = context.viewState.availableActions, context.viewState.isUnverified {
                VStack(spacing: Spacing.s12) {
                    if availableActions.contains(.interactiveVerification) {
                        SelectOptionCard(icon: .deviceMobile,
                                         tint: .blue,
                                         title: SL10n.screenSelectIdentityConfirmationOtherDevice,
                                         subtitle: SL10n.screenSelectIdentityConfirmationOtherDeviceSubtitle) {
                            context.send(viewAction: .otherDevice)
                        }
                        .accessibilityIdentifier(SelectA11yIdentifiers.identityOtherDevice)
                    }
                    if availableActions.contains(.recovery) {
                        SelectOptionCard(icon: .key,
                                         tint: .olive,
                                         title: SL10n.screenSelectIdentityConfirmationRecoveryKey,
                                         subtitle: SL10n.screenSelectIdentityConfirmationRecoveryKeySubtitle) {
                            context.send(viewAction: .recoveryKey)
                        }
                        .accessibilityIdentifier(SelectA11yIdentifiers.identityRecoveryKey)
                    }
                }
            } else {
                ProgressView()
                    .tint(.select.accent)
                    .frame(maxWidth: .infinity)
            }
        } buttons: {
            Button(SL10n.screenSelectIdentityConfirmationReset) {
                context.send(viewAction: .reset)
            }
            .buttonStyle(.select(.text, size: .medium, fillsWidth: true))
            .accessibilityIdentifier(SelectA11yIdentifiers.identityReset)
        }
        .navigationBarBackButtonHidden()
        .interactiveDismissDisabled()
        .toolbar {
            ToolbarItem(placement: .destructiveAction) {
                Button(SL10n.actionSelectSignOut) {
                    context.send(viewAction: .logout)
                }
                .tint(.select.accent)
            }
        }
    }
}

// MARK: - Previews

struct SelectIdentityConfirmationScreen_Previews: PreviewProvider, TestablePreview {
    static let viewModel = makeViewModel()
    static let loadingViewModel = makeViewModel(recoveryState: .unknown)
    
    static var previews: some View {
        NavigationStack {
            SelectIdentityConfirmationScreen(context: viewModel.context)
        }
        .previewDisplayName("Actions")
        .snapshotPreferences(expect: viewModel.context.observe(\.viewState.availableActions).map { actions in
            actions?.contains([.interactiveVerification, .recovery]) == true
        })
        
        NavigationStack {
            SelectIdentityConfirmationScreen(context: loadingViewModel.context)
        }
        .previewDisplayName("Loading")
    }
    
    static func makeViewModel(recoveryState: SecureBackupRecoveryState = .enabled) -> IdentityConfirmationScreenViewModel {
        let clientProxy = ClientProxyMock(.init())
        clientProxy.hasDevicesToVerifyAgainstReturnValue = .success(true)
        let userSession = UserSessionMock(.init(clientProxy: clientProxy))
        userSession.sessionSecurityStatePublisher = CurrentValuePublisher<SessionSecurityState, Never>(.init(verificationState: .unverified, recoveryState: recoveryState))
        return IdentityConfirmationScreenViewModel(userSession: userSession, userSettings: .mock())
    }
}
