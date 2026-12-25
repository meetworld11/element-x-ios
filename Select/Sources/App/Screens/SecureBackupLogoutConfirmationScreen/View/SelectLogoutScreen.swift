//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import SwiftUI

/// Replaces the upstream `SecureBackupLogoutConfirmationScreen` with a system question when there's another device, otherwise with a sheet.
///
/// Upstream's view model picks the question: without a recovery key, with one or with another device. It also waits for
/// the last messages to be saved before signing out.
struct SelectLogoutScreen: View {
    @Bindable var context: SecureBackupLogoutConfirmationScreenViewModel.Context
    var deletedAccount = SelectDeletedAccount()
    
    @State private var isPresented = true
    @State private var isAsking = false
    @State private var isSigningOut = false
    
    var body: some View {
        // The flow presents a full screen cover: the question and the sheet are drawn in it.
        Group {
            if context.viewState.mode == .confirmationOnly, !isDeleted {
                question
            } else {
                sheet
            }
        }
        .containerBackground(.clear, for: .navigation)
        .presentationBackground(.clear)
        .toolbarVisibility(.hidden, for: .navigationBar)
        .alert(item: $context.alertInfo)
    }
    
    private var isDeleted: Bool {
        deletedAccount.userID == context.viewState.userProfile.id
    }
    
    private var question: some View {
        Color.clear
            .selectConfirmation(SL10n.screenSelectLogoutTitle,
                                isPresented: $isAsking,
                                message: SL10n.screenSelectLogoutOtherDeviceMessage,
                                actionTitle: SL10n.actionSelectSignOut,
                                actionIdentifier: A11yIdentifiers.secureBackupLogoutConfirmationScreen.logout) {
                isSigningOut = true
                context.send(viewAction: .logout)
            }
            // Asked from the start, it could be lost while the cover appears.
            .onAppear { isAsking = true }
            .onChange(of: isAsking) { _, isAsking in
                // «Отмена»: the empty cover would stay over the settings.
                if !isAsking, !isSigningOut {
                    context.send(viewAction: .cancel)
                }
            }
    }
    
    private var sheet: some View {
        SelectSheetContainer(isPresented: isPresented) {
            isPresented = false
        } onClosed: {
            context.send(viewAction: .cancel)
        } content: {
            content
        }
    }
    
    @ViewBuilder
    private var content: some View {
        if isDeleted {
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

/// The safe way first, signing out below it in red.
private struct SelectLogoutSheet: View {
    let context: SecureBackupLogoutConfirmationScreenViewModel.Context
    let onCancel: () -> Void
    
    private var mode: SecureBackupLogoutConfirmationScreenViewMode {
        context.viewState.mode
    }
    
    var body: some View {
        SelectBottomSheet(title: title, message: message, icon: icon, isCentered: true, messageTopPadding: Spacing.s4, horizontalPadding: Spacing.s16) {
            progress
            VStack(spacing: Spacing.s8) { actions }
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
        case .confirmationOnly, .saveRecoveryKey: SL10n.screenSelectLogoutTitle
        case .noRecovery: SL10n.screenSelectLogoutNoKeyTitle
        case .waitingToStart(hasStalled: false), .backupOngoing: SL10n.screenSelectLogoutSavingTitle
        case .waitingToStart(hasStalled: true), .offline: SL10n.screenSelectLogoutOfflineTitle
        }
    }
    
    private var message: String {
        switch mode {
        // With another device the screen asks in an alert.
        case .confirmationOnly, .saveRecoveryKey: SL10n.screenSelectLogoutHasKeyMessage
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
        case .confirmationOnly, .saveRecoveryKey:
            Button(SL10n.actionSelectCheckKey) { context.send(viewAction: .checkRecoveryKey) }
                .buttonStyle(.select(fillsWidth: true))
            signOutButton(SL10n.actionSelectSignOut, kind: .dangerSecondary)
            cancelButton
        case .noRecovery:
            Button(SL10n.actionSelectSaveKey) { context.send(viewAction: .generateRecoveryKey) }
                .buttonStyle(.select(fillsWidth: true))
            signOutButton(SL10n.actionSelectSignOutWithoutKey, kind: .dangerSecondary)
            cancelButton
        case .waitingToStart(hasStalled: false), .backupOngoing:
            Button(SL10n.actionSelectWait, action: onCancel)
                .buttonStyle(.select(fillsWidth: true))
            signOutButton(SL10n.actionSelectSignOutNow, kind: .dangerText)
        case .waitingToStart(hasStalled: true), .offline:
            Button(SL10n.actionSelectStay, action: onCancel)
                .buttonStyle(.select(fillsWidth: true))
            signOutButton(SL10n.actionSelectSignOutNow, kind: .dangerText)
        }
    }
    
    private var cancelButton: some View {
        Button(SL10n.actionSelectCancel, action: onCancel)
            .buttonStyle(.select(.text, fillsWidth: true))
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
    static let savingViewModel = makeViewModel(mode: .backupOngoing(progress: 0.5))
    static let offlineViewModel = makeViewModel(mode: .offline)
    
    static var previews: some View {
        SelectLogoutSheet(context: noKeyViewModel.context) { }
            .previewLayout(.sizeThatFits)
            .previewDisplayName("Without a key")
        SelectLogoutSheet(context: hasKeyViewModel.context) { }
            .previewLayout(.sizeThatFits)
            .previewDisplayName("With a key")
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
