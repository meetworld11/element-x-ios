//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Replaces the upstream `SecureBackupScreen`: the state of the recovery key and changing it.
///
/// The recovery key is mandatory, so there's no switch to turn key storage off (AC-C22). The SDK can't list or sign out
/// the other devices, so there's no «Устройства».
struct SelectSecureBackupScreen: View {
    @Bindable var context: SecureBackupScreenViewModel.Context
    
    var body: some View {
        SelectNestedScreen(title: SL10n.screenSelectSecurityTitle) {
            SelectSectionHeader(title: SL10n.screenSelectSecurityEncryption)
            VStack(spacing: 0) {
                SelectRecoveryKeyRow(state: recoveryStateText, isSaved: context.viewState.recoveryState == .enabled) {
                    context.send(viewAction: .recoveryKey)
                }
                .accessibilityIdentifier(SelectA11yIdentifiers.securityRecoveryKey)
                if context.viewState.recoveryState == .enabled {
                    SelectListRow(title: SL10n.actionSelectChangeKey, icon: .pencilSimple, tint: .blue, accessory: .chevron) {
                        context.send(viewAction: .recoveryKey)
                    }
                }
            }
            .selectCard()
            Text(SL10n.screenSelectSecurityRecoveryKeyFootnote)
                .font(.select.caption)
                .foregroundStyle(.select.textSecondary)
                .padding(.horizontal, Spacing.s16)
        }
        .alert(item: $context.alertInfo)
    }
    
    /// `nil` until it's known.
    private var recoveryStateText: String? {
        switch context.viewState.recoveryState {
        case .enabled: SL10n.screenSelectSecurityRecoveryKeySaved
        case .disabled: SL10n.screenSelectSecurityRecoveryKeyNotSet
        case .incomplete: SL10n.screenSelectSecurityRecoveryKeyNotConfirmed
        case .settingUp, .unknown: nil
        }
    }
}

/// The recovery key with its state in a badge: green once it's saved, red while it needs something done.
private struct SelectRecoveryKeyRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// Of the icon's tile, for the divider under the text.
    @ScaledMetric(relativeTo: .largeTitle) private var tileSize: CGFloat = 30
    
    let state: String?
    let isSaved: Bool
    let action: () -> Void
    
    private var needsAction: Bool {
        state != nil && !isSaved
    }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.s12) {
                SelectIconTile(.key, tint: needsAction ? .pink : .green)
                let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s4)) : AnyLayout(HStackLayout(spacing: Spacing.s8))
                layout {
                    Text(SL10n.screenSelectRecoveryKeyTitle)
                        .font(.select.body)
                        .foregroundStyle(.select.textPrimary)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if let state {
                        badge(state)
                    }
                }
                SelectIconView(.caretRight, size: 16)
                    .foregroundStyle(.select.textSecondary)
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s8)
            .frame(minHeight: 52)
            .overlay(alignment: .bottom) {
                SelectDivider()
                    .padding(.leading, Spacing.s16 + tileSize + Spacing.s12)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    
    private func badge(_ state: String) -> some View {
        Text(state)
            .font(.select.captionEmphasis)
            .foregroundStyle(needsAction ? .select.danger : .select.accent)
            .padding(.horizontal, Spacing.s8)
            .padding(.vertical, Spacing.s3)
            .background(needsAction ? Color.select.danger.opacity(0.1) : Color.select.accentSubtle, in: Capsule(style: .circular))
            .fixedSize(horizontal: !dynamicTypeSize.isAccessibilitySize, vertical: true)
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
