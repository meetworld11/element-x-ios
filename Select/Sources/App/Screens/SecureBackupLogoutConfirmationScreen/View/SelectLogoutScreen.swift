//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import SwiftUI

/// Replaces the upstream `SecureBackupLogoutConfirmationScreen` with a sheet (Figma «Настройки: выход без ключа» 1:3636).
///
/// Upstream's view model picks the question: without a recovery key, with one or with another device. It also waits for
/// the last messages to be saved before signing out.
struct SelectLogoutScreen: View {
    @Bindable var context: SecureBackupLogoutConfirmationScreenViewModel.Context
    var deletedAccount = SelectDeletedAccount()
    
    @State private var isPresented = true
    
    var body: some View {
        // The flow presents a full screen cover: the sheet is drawn in it.
        SelectSheetContainer(isPresented: isPresented) {
            isPresented = false
        } onClosed: {
            context.send(viewAction: .cancel)
        } content: {
            content
        }
        .containerBackground(.clear, for: .navigation)
        .presentationBackground(.clear)
        .toolbarVisibility(.hidden, for: .navigationBar)
        .alert(item: $context.alertInfo)
    }
    
    @ViewBuilder
    private var content: some View {
        if deletedAccount.userID == context.viewState.userProfile.id {
            ProgressView()
                .padding(Spacing.s32)
                .frame(maxWidth: .infinity)
                .selectSheetDismissDisabled(true)
                .onAppear { deletedAccount.signOut(context) }
        } else {
            SelectLogoutSheet(context: context) { isPresented = false }
        }
    }
}

private struct SelectLogoutSheet: View {
    let context: SecureBackupLogoutConfirmationScreenViewModel.Context
    let onCancel: () -> Void
    
    private var mode: SecureBackupLogoutConfirmationScreenViewMode {
        context.viewState.mode
    }
    
    var body: some View {
        SelectBottomSheet(title: title, message: message, icon: icon, isCentered: true, messageTopPadding: Spacing.s4, horizontalPadding: Spacing.s16) {
            progress
            VStack(spacing: Spacing.s8) {
                actions
                Button(SL10n.actionSelectCancel, action: onCancel)
                    .buttonStyle(.select(.secondary, fillsWidth: true))
            }
            .padding(.top, Spacing.s8)
        }
    }
    
    /// A warning where the messages can be lost.
    private var icon: SelectIcon? {
        switch mode {
        case .saveRecoveryKey, .noRecovery, .waitingToStart(hasStalled: true), .offline: .warning
        case .confirmationOnly, .waitingToStart(hasStalled: false), .backupOngoing: nil
        }
    }
    
    private var title: String {
        switch mode {
        case .confirmationOnly, .saveRecoveryKey, .noRecovery: SL10n.screenSelectLogoutTitle
        case .waitingToStart(hasStalled: false), .backupOngoing: SL10n.screenSelectLogoutSavingTitle
        case .waitingToStart(hasStalled: true), .offline: SL10n.screenSelectLogoutOfflineTitle
        }
    }
    
    private var message: String {
        switch mode {
        case .confirmationOnly: SL10n.screenSelectLogoutOtherDeviceMessage
        case .saveRecoveryKey: SL10n.screenSelectLogoutHasKeyMessage
        case .noRecovery: SL10n.screenSelectLogoutNoKeyMessage
        case .waitingToStart(hasStalled: false), .backupOngoing: SL10n.screenSelectLogoutSavingMessage
        case .waitingToStart(hasStalled: true), .offline: SL10n.screenSelectLogoutOfflineMessage
        }
    }
    
    @ViewBuilder
    private var progress: some View {
        switch mode {
        case .waitingToStart:
            ProgressView()
        case .backupOngoing(let progress):
            ProgressView(value: progress)
                .tint(.select.accent)
        case .confirmationOnly, .saveRecoveryKey, .noRecovery, .offline:
            EmptyView()
        }
    }
    
    @ViewBuilder
    private var actions: some View {
        switch mode {
        case .confirmationOnly:
            signOutButton(SL10n.actionSelectSignOut, kind: .danger)
        case .saveRecoveryKey:
            signOutButton(SL10n.actionSelectSignOut, kind: .danger)
            Button(SL10n.actionSelectCheckKey) { context.send(viewAction: .checkRecoveryKey) }
                .buttonStyle(.select(.text, fillsWidth: true))
            Button(SL10n.actionSelectCreateNewKey) { context.send(viewAction: .generateRecoveryKey) }
                .buttonStyle(.select(.text, fillsWidth: true))
        case .noRecovery:
            Button(SL10n.actionSelectSaveKey) { context.send(viewAction: .generateRecoveryKey) }
                .buttonStyle(.select(fillsWidth: true))
            signOutButton(SL10n.actionSelectSignOutWithoutKey, kind: .dangerText)
        case .waitingToStart, .backupOngoing, .offline:
            signOutButton(SL10n.actionSelectSignOutNow, kind: .dangerText)
        }
    }
    
    private func signOutButton(_ title: String, kind: SelectButtonStyle.Kind) -> some View {
        Button(title) { context.send(viewAction: .logout) }
            .buttonStyle(.select(kind, fillsWidth: true))
            .accessibilityIdentifier(A11yIdentifiers.secureBackupLogoutConfirmationScreen.logout)
    }
}

// MARK: - Previews

struct SelectLogoutScreen_Previews: PreviewProvider, TestablePreview {
    static let noKeyViewModel = makeViewModel(mode: .noRecovery)
    static let hasKeyViewModel = makeViewModel(mode: .saveRecoveryKey)
    static let otherDeviceViewModel = makeViewModel(mode: .confirmationOnly)
    static let savingViewModel = makeViewModel(mode: .backupOngoing(progress: 0.5))
    static let offlineViewModel = makeViewModel(mode: .offline)
    
    static var previews: some View {
        SelectLogoutSheet(context: noKeyViewModel.context) { }
            .previewLayout(.sizeThatFits)
            .previewDisplayName("Without a key")
        SelectLogoutSheet(context: hasKeyViewModel.context) { }
            .previewLayout(.sizeThatFits)
            .previewDisplayName("With a key")
        SelectLogoutSheet(context: otherDeviceViewModel.context) { }
            .previewLayout(.sizeThatFits)
            .previewDisplayName("With another device")
        SelectLogoutSheet(context: savingViewModel.context) { }
            .previewLayout(.sizeThatFits)
            .snapshotPreferences(expect: savingViewModel.context.observe(\.viewState.mode).map { $0 == .backupOngoing(progress: 0.5) })
            .previewDisplayName("Saving")
        SelectLogoutSheet(context: offlineViewModel.context) { }
            .previewLayout(.sizeThatFits)
            .snapshotPreferences(expect: offlineViewModel.context.observe(\.viewState.mode).map { $0 == .offline })
            .previewDisplayName("Offline")
    }
    
    static func makeViewModel(mode: SecureBackupLogoutConfirmationScreenViewMode) -> SecureBackupLogoutConfirmationScreenViewModel {
        let clientProxy = ClientProxyMock(.init(homeserverReachability: mode == .offline ? .unreachable : .reachable))
        let secureBackupController = SecureBackupControllerMock()
        secureBackupController.keyBackupState = CurrentValueSubject<SecureBackupKeyBackupState, Never>(.enabled).asCurrentValuePublisher()
        
        secureBackupController.waitForKeyBackupUploadUploadStateSubjectClosure = { uploadStateSubject in
            if case .backupOngoing = mode {
                uploadStateSubject.send(.uploading(uploadedKeyCount: 50, totalKeyCount: 100))
            }
            
            return .success(())
        }
        clientProxy.secureBackupController = secureBackupController
        
        // The later modes are reached by attempting to log out from the first one.
        let viewModel = SecureBackupLogoutConfirmationScreenViewModel(userSession: UserSessionMock(.init(clientProxy: clientProxy)),
                                                                      mode: mode.isInitial ? mode : .saveRecoveryKey)
        
        if !mode.isInitial {
            viewModel.context.send(viewAction: .logout)
        }
        
        return viewModel
    }
}
