//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Replaces the upstream `EncryptionResetScreen`: what the reset of the keys keeps and what it loses, before the
/// WhatsApp code. Upstream's confirmation alert stays.
struct SelectEncryptionResetScreen: View {
    @Bindable var context: EncryptionResetScreenViewModel.Context
    
    private var mode: EncryptionResetScreenMode {
        context.viewState.mode
    }
    
    /// Without encrypted chats there's nothing to lose.
    private var losesMessages: Bool {
        switch mode {
        case .hasConfirmationOptions, .noOptionsWithEncryptedRooms: true
        case .noOptionsWithoutEncryptedRooms: false
        }
    }
    
    var body: some View {
        SelectTitledLayout(title: mode.isResetTheOnlyOption ? SL10n.screenSelectResetNoOptionsTitle : SL10n.screenSelectResetTitle,
                           message: mode.isResetTheOnlyOption ? SL10n.screenSelectResetNoOptionsMessage : SL10n.screenSelectResetMessage,
                           topPadding: Spacing.s8) {
            VStack(spacing: 0) {
                switch mode {
                case .hasConfirmationOptions:
                    consequences
                    divider
                    SelectIconNote(icon: .deviceMobile, text: SL10n.screenSelectResetDevices, tint: .grey)
                case .noOptionsWithEncryptedRooms:
                    consequences
                case .noOptionsWithoutEncryptedRooms:
                    SelectIconNote(icon: .checkCircle, text: SL10n.screenSelectResetNoChats, tint: .green)
                }
            }
            .selectCard(fill: .select.bgGrouped)
        } buttons: {
            Button(SL10n.actionSelectContinueReset) {
                context.send(viewAction: .reset)
            }
            .buttonStyle(.select(losesMessages ? .danger : .primary, size: .medium, fillsWidth: true))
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
    
    /// The colour tells what stays and what is lost.
    @ViewBuilder
    private var consequences: some View {
        SelectIconNote(icon: .checkCircle, text: SL10n.screenSelectResetKept, tint: .green)
        divider
        SelectIconNote(icon: .eyeSlash, text: SL10n.screenSelectResetLost, tint: .pink)
        divider
        SelectIconNote(icon: .usersThree, text: SL10n.screenSelectResetContacts, tint: .blue)
    }
    
    private var divider: some View {
        SelectDivider()
            // Up to the text after the icon.
            .padding(.leading, Spacing.s16 + Spacing.s32 + Spacing.s10)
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
