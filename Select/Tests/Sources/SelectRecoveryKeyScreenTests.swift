//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import MatrixRustSDKMocks
import Testing

struct SelectRecoveryKeyScreenTests {
    @Test("The key splits into groups of 4, spaces ignored")
    func groups() {
        #expect(SelectRecoveryKeyScreen.groups(of: "EsTM njec uH") == ["EsTM", "njec", "uH"])
        #expect(SelectRecoveryKeyScreen.groups(of: "EsTMnjecuHYA") == ["EsTM", "njec", "uHYA"])
        #expect(SelectRecoveryKeyScreen.groups(of: "").isEmpty)
    }
    
    @Test("The highlighted group is the one being typed, and the next one only once it's complete",
          arguments: [("", 0), ("E", 0), ("EsT", 0), ("EsTM", 1), ("EsTMn", 1), ("EsTMnjec", 2), (String(repeating: "a", count: 48), 11)])
    func currentGroup(key: String, index: Int) {
        #expect(SelectRecoveryKeyScreen.currentGroupIndex(in: SelectRecoveryKeyScreen.groups(of: key)) == index)
    }
    
    @Test("Every session's recovery key screen is Select's, with the upstream view model")
    func hook() async throws {
        let userHooks = SelectUserSessionHook(runtime: SelectRuntime()).makeUserHooks(for: ClientProxyMock(.init()))
        let backupController = SecureBackupControllerMock(.init(recoveryState: .incomplete))
        backupController.confirmRecoveryKeyReturnValue = .success(())
        let parameters = SecureBackupRecoveryKeyScreenCoordinatorParameters(secureBackupController: backupController,
                                                                            userIndicatorController: UserIndicatorControllerMock(),
                                                                            isModallyPresented: false)
        
        let coordinator = try #require(userHooks.recoveryKeyScreenHook.makeCoordinator(parameters: parameters, isCheckingKey: false) as? SelectRecoveryKeyScreenCoordinator)
        coordinator.start()
        #expect(coordinator.viewModel.context.viewState.mode == .fixRecovery)
        
        let deferred = deferFulfillment(coordinator.actions) { _ in true }
        coordinator.viewModel.context.confirmationRecoveryKey = "EsTM"
        coordinator.viewModel.context.send(viewAction: .confirmKey)
        try await deferred.fulfill()
        #expect(backupController.confirmRecoveryKeyReceivedKey == "EsTM")
    }
    
    @Test("The button signs in at the sign-in and confirms the key anywhere else",
          arguments: [(SecureBackupRecoveryState.incomplete, false, false, true),
                      (.incomplete, true, false, false),
                      (.enabled, false, true, false)])
    func confirmTitle(recoveryState: SecureBackupRecoveryState, isModallyPresented: Bool, isCheckingKey: Bool, isSigningIn: Bool) {
        let viewModel = SecureBackupRecoveryKeyScreenViewModel(secureBackupController: SecureBackupControllerMock(.init(recoveryState: recoveryState)),
                                                               userIndicatorController: UserIndicatorControllerMock(),
                                                               isModallyPresented: isModallyPresented,
                                                               isCheckingKey: isCheckingKey)
        #expect(viewModel.context.viewState.selectConfirmTitle == (isSigningIn ? SL10n.actionSelectSignIn : SL10n.actionSelectConfirm))
    }
    
    @Test("A checked and a changed key have their own Select titles, and the end of signing out its button")
    func completedTexts() {
        let backupController = SecureBackupControllerMock(.init(recoveryState: .enabled))
        backupController.generateRecoveryKeyReturnValue = "EsTM"
        let changedKey = SecureBackupRecoveryKeyScreenViewModel(secureBackupController: backupController,
                                                                userIndicatorController: UserIndicatorControllerMock(),
                                                                isModallyPresented: false)
        let checkedKey = SecureBackupRecoveryKeyScreenViewModel(secureBackupController: backupController,
                                                                userIndicatorController: UserIndicatorControllerMock(),
                                                                isModallyPresented: false,
                                                                isCheckingKey: true,
                                                                presentationContext: .deviceRemoval)
        
        #expect(changedKey.context.viewState.selectCompletedTitle == SL10n.screenSelectRecoveryKeyChangedTitle)
        #expect(changedKey.context.viewState.selectCompletionButtonTitle == changedKey.context.viewState.completionButtonTitle)
        #expect(checkedKey.context.viewState.selectCompletedTitle == SL10n.screenSelectRecoveryKeyCheckedTitle)
        #expect(checkedKey.context.viewState.selectCompletionButtonTitle == SL10n.screenSelectRecoveryKeyContinueSignOut)
    }
    
    @Test("Copying the key shows the Select toast and lets the user finish")
    func copyKey() {
        let backupController = SecureBackupControllerMock(.init(recoveryState: .disabled))
        backupController.generateRecoveryKeyReturnValue = "EsTM"
        let userIndicatorController = UserIndicatorControllerMock()
        let coordinator = SelectRecoveryKeyScreenCoordinator(parameters: .init(secureBackupController: backupController,
                                                                               userIndicatorController: userIndicatorController,
                                                                               isModallyPresented: false),
                                                             isCheckingKey: false,
                                                             runtime: SelectRuntime())
        #expect(!coordinator.viewModel.context.viewState.doneButtonEnabled)
        
        coordinator.copyKey()
        
        #expect(userIndicatorController.submitIndicatorDelayReceivedArguments?.indicator.title == SL10n.screenSelectRecoveryKeyCopied)
        #expect(coordinator.viewModel.context.viewState.doneButtonEnabled)
    }
    
    @Test("The session hook keeps the user settings and leaves restored clients alone")
    func sessionHookDefaults() async {
        let hook = SelectUserSessionHook(runtime: SelectRuntime())
        let userSettings = UserSettings.mock()
        
        #expect(hook.configure(userSettings, forHomeserver: "select.test") === userSettings)
        await hook.updateRestoredClient(ClientSDKMock())
    }
}
