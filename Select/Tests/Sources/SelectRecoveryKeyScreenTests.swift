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
    
    @Test("The session hook keeps the user settings and leaves restored clients alone")
    func sessionHookDefaults() async {
        let hook = SelectUserSessionHook(runtime: SelectRuntime())
        let userSettings = UserSettings.mock()
        
        #expect(hook.configure(userSettings, forHomeserver: "select.test") === userSettings)
        await hook.updateRestoredClient(ClientSDKMock())
    }
}
