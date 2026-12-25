//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Testing

struct SelectDefaultNotificationsModelTests {
    let notificationSettings = NotificationSettingsProxyMock(with: .init())
    let model: SelectDefaultNotificationsModel
    
    init() {
        model = SelectDefaultNotificationsModel(notificationSettings: notificationSettings)
    }
    
    @Test("Direct chats and groups load apart; different modes of encrypted and unencrypted rooms count as on, like upstream")
    func load() async {
        notificationSettings.getDefaultRoomNotificationModeIsEncryptedIsOneToOneClosure = { isEncrypted, isOneToOne in
            isOneToOne && isEncrypted ? .allMessages : .mentionsAndKeywordsOnly
        }
        #expect(model.enabledKinds == nil)
        
        await model.load()
        
        #expect(model.isEnabled(.direct))
        #expect(!model.isEnabled(.group))
    }
    
    @Test("Turning a kind of chats off leaves the mentions, for encrypted and unencrypted rooms; turning it on brings all messages")
    func toggle() async {
        var saved: [SavedMode] = []
        notificationSettings.setDefaultRoomNotificationModeIsEncryptedIsOneToOneModeClosure = { saved.append(SavedMode(isEncrypted: $0, isOneToOne: $1, mode: $2)) }
        await model.load()
        #expect(model.isEnabled(.group))
        
        await model.setEnabled(false, for: .group)
        
        #expect(!model.isEnabled(.group))
        #expect(model.isEnabled(.direct))
        #expect(Set(saved.map(\.isEncrypted)) == [true, false])
        #expect(saved.allSatisfy { !$0.isOneToOne && $0.mode == .mentionsAndKeywordsOnly })
        
        saved = []
        await model.setEnabled(true, for: .direct)
        #expect(saved.allSatisfy { $0.isOneToOne && $0.mode == .allMessages })
        #expect(saved.count == 2)
        #expect(model.savingKinds.isEmpty)
        #expect(!model.hasFailed)
    }
    
    @Test("A refused change shows the server's mode again and says so")
    func failure() async {
        await model.load()
        notificationSettings.setDefaultRoomNotificationModeIsEncryptedIsOneToOneModeClosure = nil
        notificationSettings.setDefaultRoomNotificationModeIsEncryptedIsOneToOneModeThrowableError = ClientProxyError.forbiddenAccess
        
        await model.setEnabled(false, for: .direct)
        
        #expect(model.isEnabled(.direct))
        #expect(model.hasFailed)
        model.dismissFailure()
        #expect(!model.hasFailed)
    }
    
    @Test("A change from another device shows without opening the screen again")
    func remoteChange() async throws {
        await model.load()
        #expect(model.isEnabled(.direct))
        notificationSettings.getDefaultRoomNotificationModeIsEncryptedIsOneToOneReturnValue = .mentionsAndKeywordsOnly
        
        let deferred = deferFulfillment(model.observe(\.enabledKinds)) { $0 == [] }
        notificationSettings.callbacks.send(.settingsDidChange)
        try await deferred.fulfill()
    }
    
    @Test("Settings read during a save don't move the switch back; they are read again at its end")
    func changeDuringSave() async {
        await model.load()
        notificationSettings.setDefaultRoomNotificationModeIsEncryptedIsOneToOneModeClosure = { [notificationSettings, model] _, _, mode in
            // The server's old mode, read in the middle of the save.
            await model.load()
            #expect(!model.isEnabled(.direct))
            notificationSettings.getDefaultRoomNotificationModeIsEncryptedIsOneToOneReturnValue = mode
        }
        
        await model.setEnabled(false, for: .direct)
        
        #expect(model.enabledKinds == [], "The mock has one mode for both kinds")
    }
    
    @Test("A switch takes the next tap only once its last change is saved and read back")
    func settled() async throws {
        let userNotificationCenter = UserNotificationCenterMock()
        userNotificationCenter.authorizationStatusReturnValue = .authorized
        let viewModel = NotificationSettingsScreenViewModel(userSettings: .mock(),
                                                            userNotificationCenter: userNotificationCenter,
                                                            notificationToneManager: NotificationToneManagerMock(.init()),
                                                            notificationSettingsProxy: notificationSettings,
                                                            userIndicatorController: UserIndicatorControllerMock(),
                                                            isModallyPresented: false)
        let context = viewModel.context
        #expect(!context.viewState.isSettled)
        let deferredSettings = deferFulfillment(context.observe(\.viewState.isSettled)) { $0 }
        viewModel.fetchInitialContent()
        try await deferredSettings.fulfill()
        
        // Saved, but not read back yet.
        context.invitationsEnabled = false
        await viewModel.enableInvitations(false)
        #expect(!context.viewState.applyingChange)
        #expect(!context.viewState.isSettled)
        
        notificationSettings.isInviteForMeEnabledReturnValue = false
        let deferred = deferFulfillment(context.observe(\.viewState.isSettled)) { $0 }
        notificationSettings.callbacks.send(.settingsDidChange)
        try await deferred.fulfill()
        #expect(!context.invitationsEnabled)
    }
    
    @Test("The switch of the device turns the notifications off and on again")
    func deviceSwitch() {
        let userSettings = UserSettings.mock()
        userSettings.account.enableNotifications = true
        let userNotificationCenter = UserNotificationCenterMock()
        userNotificationCenter.authorizationStatusReturnValue = .authorized
        let viewModel = NotificationSettingsScreenViewModel(userSettings: userSettings,
                                                            userNotificationCenter: userNotificationCenter,
                                                            notificationToneManager: NotificationToneManagerMock(.init()),
                                                            notificationSettingsProxy: notificationSettings,
                                                            userIndicatorController: UserIndicatorControllerMock(),
                                                            isModallyPresented: false)
        
        viewModel.context.send(viewAction: .changedEnableNotifications)
        #expect(!userSettings.account.enableNotifications)
        #expect(!viewModel.context.enableNotifications)
        
        viewModel.context.send(viewAction: .changedEnableNotifications)
        #expect(userSettings.account.enableNotifications)
        #expect(viewModel.context.enableNotifications)
    }
    
    @Test("Nothing is saved before the modes load")
    func toggleBeforeLoading() async {
        await model.setEnabled(true, for: .direct)
        
        #expect(notificationSettings.setDefaultRoomNotificationModeIsEncryptedIsOneToOneModeCallsCount == 0)
    }
    
    @Test("The bundled sounds don't say «Element»; the others keep their names")
    func toneTitles() {
        #expect(NotificationToneManager.allDefaultAlerts.allSatisfy { !$0.selectTitle.contains("Element") })
        #expect(NotificationTone.createCustomUserSound(filename: "Мой звук.caf").selectTitle == "Мой звук")
    }
}

private struct SavedMode {
    let isEncrypted: Bool
    let isOneToOne: Bool
    let mode: RoomNotificationModeProxy
}
