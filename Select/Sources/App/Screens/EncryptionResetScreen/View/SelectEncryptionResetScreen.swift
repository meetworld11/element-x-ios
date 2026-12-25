//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Replaces the upstream `EncryptionResetScreen`: what the reset of the keys keeps and what it loses, before the
/// WhatsApp code (Figma «Сброс ключей: код из WhatsApp», 2041:84).
///
/// Not in Figma: it looks like the screens around it. Upstream's confirmation alert stays.
struct SelectEncryptionResetScreen: View {
    @Bindable var context: EncryptionResetScreenViewModel.Context
    
    private var mode: EncryptionResetScreenMode {
        context.viewState.mode
    }
    
    var body: some View {
        SelectTitledLayout(title: mode.isResetTheOnlyOption ? SL10n.screenSelectResetNoOptionsTitle : SL10n.screenSelectResetTitle,
                           message: mode.isResetTheOnlyOption ? SL10n.screenSelectResetNoOptionsMessage : SL10n.screenSelectResetMessage,
                           topPadding: Spacing.s8) {
            VStack(spacing: 0) {
                switch mode {
                case .hasConfirmationOptions:
                    consequences
                    SelectDivider()
                    row(.deviceMobile, SL10n.screenSelectResetDevices)
                case .noOptionsWithEncryptedRooms:
                    consequences
                case .noOptionsWithoutEncryptedRooms:
                    row(.checkCircle, SL10n.screenSelectResetNoChats, isKept: true)
                }
            }
            .selectCard()
        } buttons: {
            Button(SL10n.actionSelectContinueReset) {
                context.send(viewAction: .reset)
            }
            .buttonStyle(.select(mode.isResetTheOnlyOption ? .primary : .danger, size: .medium, fillsWidth: true))
            .accessibilityIdentifier(A11yIdentifiers.encryptionResetScreen.continueReset)
            
            if mode.isResetTheOnlyOption {
                Button(SL10n.actionSelectSignOut) {
                    context.send(viewAction: .signOut)
                }
                .buttonStyle(.select(.text, size: .medium, fillsWidth: true))
                .accessibilityIdentifier(A11yIdentifiers.encryptionResetScreen.signOut)
            }
        }
        .interactiveDismissDisabled()
        .toolbar {
            if !mode.isResetTheOnlyOption {
                ToolbarItem(placement: .cancellationAction) {
                    Button(SL10n.actionSelectCancel) {
                        context.send(viewAction: .cancel)
                    }
                    .tint(.select.accent)
                    .accessibilityIdentifier(A11yIdentifiers.encryptionResetScreen.cancel)
                }
            }
        }
        .toolbarVisibility(.visible, for: .navigationBar)
        .alert(item: $context.alertInfo)
    }
    
    @ViewBuilder
    private var consequences: some View {
        row(.checkCircle, SL10n.screenSelectResetKept, isKept: true)
        SelectDivider()
        row(.eyeSlash, SL10n.screenSelectResetLost)
        SelectDivider()
        row(.usersThree, SL10n.screenSelectResetContacts)
    }
    
    private func row(_ icon: SelectIcon, _ title: String, isKept: Bool = false) -> some View {
        SelectIconNote(icon: icon, text: title, color: isKept ? .select.accent : .select.textSecondary, fill: .select.bgSecondary, font: .select.body)
    }
}

// MARK: - Previews

struct SelectEncryptionResetScreen_Previews: PreviewProvider, TestablePreview {
    static let hasOptionsViewModel = makeViewModel(mode: .hasConfirmationOptions)
    static let encryptedRoomsViewModel = makeViewModel(mode: .noOptionsWithEncryptedRooms)
    static let noRoomsViewModel = makeViewModel(mode: .noOptionsWithoutEncryptedRooms)
    
    static var previews: some View {
        NavigationStack { SelectEncryptionResetScreen(context: hasOptionsViewModel.context) }
            .previewDisplayName("Has confirmation options")
        NavigationStack { SelectEncryptionResetScreen(context: encryptedRoomsViewModel.context) }
            .previewDisplayName("No options, encrypted chats")
        NavigationStack { SelectEncryptionResetScreen(context: noRoomsViewModel.context) }
            .previewDisplayName("No options, no chats")
    }
    
    static func makeViewModel(mode: EncryptionResetScreenMode) -> EncryptionResetScreenViewModel {
        EncryptionResetScreenViewModel(clientProxy: ClientProxyMock(.init()),
                                       mode: mode,
                                       userIndicatorController: UserIndicatorControllerMock())
    }
}
