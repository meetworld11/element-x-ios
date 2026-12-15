//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Replaces the upstream `SecureBackupScreen` (Figma «Безопасность», 2004:129, the «Шифрование» section).
///
/// The recovery key is mandatory, so there's no switch to turn key storage off (AC-C22).
struct SelectSecureBackupScreen: View {
    @Bindable var context: SecureBackupScreenViewModel.Context
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s8) {
                SelectSectionHeader(title: SL10n.screenSelectSecurityEncryption)
                VStack(spacing: 0) {
                    SelectListRow(title: SL10n.screenSelectRecoveryKeyTitle, accessory: .detail(recoveryStateText)) {
                        context.send(viewAction: .recoveryKey)
                    }
                    .accessibilityIdentifier(SelectA11yIdentifiers.securityRecoveryKey)
                }
                .background(.select.bgCard, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                Text(SL10n.screenSelectSecurityRecoveryKeyFootnote)
                    .font(.select.caption)
                    .foregroundStyle(.select.textSecondary)
                    .padding(.horizontal, Spacing.s4)
            }
            .padding(Spacing.s16)
        }
        .background(Color.select.bgSecondary.ignoresSafeArea())
        .navigationTitle(SL10n.screenSelectSecurityTitle)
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
            .previewDisplayName("Saved")
        NavigationStack { SelectSecureBackupScreen(context: incompleteViewModel.context) }
            .previewDisplayName("Not confirmed")
    }
    
    static func makeViewModel(recoveryState: SecureBackupRecoveryState) -> SecureBackupScreenViewModel {
        SecureBackupScreenViewModel(secureBackupController: SecureBackupControllerMock(.init(recoveryState: recoveryState)),
                                    userIndicatorController: UserIndicatorControllerMock(),
                                    chatBackupDetailsURL: .sharedPublicDirectory)
    }
}
