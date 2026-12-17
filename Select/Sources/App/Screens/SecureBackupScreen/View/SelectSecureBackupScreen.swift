//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Replaces the upstream `SecureBackupScreen` (Figma «Безопасность», 2004:129, the «Шифрование» section).
///
/// The recovery key is mandatory, so there's no switch to turn key storage off (AC-C22). The SDK can't list or sign out
/// the other devices, so there's no «Устройства».
struct SelectSecureBackupScreen: View {
    @Bindable var context: SecureBackupScreenViewModel.Context
    
    var body: some View {
        SelectNestedScreen(parentTitle: SL10n.screenSelectTabSettings, title: SL10n.screenSelectSecurityTitle) {
            SelectSectionHeader(title: SL10n.screenSelectSecurityEncryption)
            VStack(spacing: 0) {
                SelectListRow(title: SL10n.screenSelectRecoveryKeyTitle, accessory: .detail(recoveryStateText), minHeight: 48) {
                    context.send(viewAction: .recoveryKey)
                }
                .accessibilityIdentifier(SelectA11yIdentifiers.securityRecoveryKey)
                if context.viewState.recoveryState == .enabled {
                    SelectListRow(title: SL10n.actionSelectChangeKey, accessory: .chevron, minHeight: 48) {
                        context.send(viewAction: .recoveryKey)
                    }
                }
            }
            .selectCard()
        }
        .alert(item: $context.alertInfo)
    }
    
    private var recoveryStateText: String {
        switch context.viewState.recoveryState {
        case .enabled: SL10n.screenSelectSecurityRecoveryKeySaved
        case .disabled: SL10n.screenSelectSecurityRecoveryKeyNotSet
        case .incomplete: SL10n.screenSelectSecurityRecoveryKeyNotConfirmed
        case .settingUp, .unknown: ""
        }
    }
}

// MARK: - Previews

struct SelectSecureBackupScreen_Previews: PreviewProvider, TestablePreview {
    static let enabledViewModel = makeViewModel(recoveryState: .enabled)
    static let incompleteViewModel = makeViewModel(recoveryState: .incomplete)
    
    static var previews: some View {
        NavigationStack { SelectSecureBackupScreen(context: enabledViewModel.context) }
            .snapshotPreferences(expect: enabledViewModel.context.observe(\.viewState.recoveryState).map { $0 == .enabled })
            .previewDisplayName("Saved")
        NavigationStack { SelectSecureBackupScreen(context: incompleteViewModel.context) }
            .snapshotPreferences(expect: incompleteViewModel.context.observe(\.viewState.recoveryState).map { $0 == .incomplete })
            .previewDisplayName("Not confirmed")
    }
    
    static func makeViewModel(recoveryState: SecureBackupRecoveryState) -> SecureBackupScreenViewModel {
        SecureBackupScreenViewModel(secureBackupController: SecureBackupControllerMock(.init(recoveryState: recoveryState)),
                                    userIndicatorController: UserIndicatorControllerMock(),
                                    chatBackupDetailsURL: .sharedPublicDirectory)
    }
}
