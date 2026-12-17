//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import SwiftUI

// MARK: - Previews

/// The settings screens the app takes from upstream as they are, in the Select theme, to compare with Figma:
/// «Уведомления» 2004:2, «Редактирование профиля» 2004:291, «Настройки: выход без ключа» 1:3636.
struct SelectUpstreamSettings_Previews: PreviewProvider, TestablePreview {
    static let notifications = {
        let notificationCenter = UserNotificationCenterMock()
        notificationCenter.authorizationStatusReturnValue = .authorized
        let settingsProxy = NotificationSettingsProxyMock(with: .init())
        settingsProxy.getDefaultRoomNotificationModeIsEncryptedIsOneToOneReturnValue = .allMessages
        settingsProxy.isRoomMentionEnabledReturnValue = true
        settingsProxy.isCallEnabledReturnValue = true
        let viewModel = NotificationSettingsScreenViewModel(userSettings: .mock(),
                                                            userNotificationCenter: notificationCenter,
                                                            notificationToneManager: NotificationToneManagerMock(.init()),
                                                            notificationSettingsProxy: settingsProxy,
                                                            userIndicatorController: UserIndicatorControllerMock(),
                                                            isModallyPresented: false)
        viewModel.fetchInitialContent()
        return viewModel
    }()
    
    static let profile = UserDetailsEditScreenViewModel(userSession: UserSessionMock(.init(clientProxy: ClientProxyMock(.init(userID: "@anna_smirnova:select.test",
                                                                                                                              displayName: "Анна Смирнова")))),
    mediaUploadingPreprocessor: .init(userSettings: .mock()),
    appMediator: AppMediatorMock(.init()),
    userIndicatorController: UserIndicatorControllerMock())
    
    static let logout = {
        let clientProxy = ClientProxyMock(.init(userID: "@anna_smirnova:select.test"))
        let secureBackupController = SecureBackupControllerMock()
        secureBackupController.keyBackupState = CurrentValueSubject<SecureBackupKeyBackupState, Never>(.enabled).asCurrentValuePublisher()
        clientProxy.secureBackupController = secureBackupController
        return SecureBackupLogoutConfirmationScreenViewModel(userSession: UserSessionMock(.init(clientProxy: clientProxy)), mode: .noRecovery)
    }()
    
    static var previews: some View {
        NavigationStack { NotificationSettingsScreen(context: notifications.context) }
            .snapshotPreferences(expect: notifications.context.observe(\.viewState.settings).map { $0 != nil })
            .previewDisplayName("Notifications")
        
        NavigationStack { UserDetailsEditScreen(context: profile.context) }
            .previewLayout(.fixed(width: 402, height: 878))
            .previewDisplayName("Profile")
        
        NavigationStack { SecureBackupLogoutConfirmationScreen(context: logout.context) }
            .previewDisplayName("Log out without a key")
    }
}
