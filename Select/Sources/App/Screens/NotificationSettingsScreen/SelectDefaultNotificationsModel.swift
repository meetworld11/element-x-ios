//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import Foundation
import Observation

/// Which chats notify of every message («Личные чаты», «Группы»): the account's default notification modes.
///
/// Off means mentions only: Matrix has no other default mode.
@Observable
final class SelectDefaultNotificationsModel {
    enum ChatKind: CaseIterable {
        case direct
        case group
    }
    
    /// `nil` until it loads.
    private(set) var enabledKinds: Set<ChatKind>?
    private(set) var savingKinds: Set<ChatKind> = []
    private(set) var hasFailed = false
    
    @ObservationIgnored private let notificationSettings: NotificationSettingsProxyProtocol
    @ObservationIgnored private var cancellable: AnyCancellable?
    /// The settings changed during a save, which reads them again at its end.
    @ObservationIgnored private var needsLoading = false
    
    init(notificationSettings: NotificationSettingsProxyProtocol, enabledKinds: Set<ChatKind>? = nil) {
        self.notificationSettings = notificationSettings
        self.enabledKinds = enabledKinds
        // Also from another device.
        cancellable = notificationSettings.callbacks
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                Task { await self?.load() }
            }
    }
    
    func load() async {
        var enabledKinds: Set<ChatKind> = []
        for kind in ChatKind.allCases {
            let isEnabled = await loadIsEnabled(kind)
            if isEnabled {
                enabledKinds.insert(kind)
            }
        }
        // A switch the user has just moved isn't moved back.
        if savingKinds.isEmpty {
            self.enabledKinds = enabledKinds
            needsLoading = false
        } else {
            needsLoading = true
        }
    }
    
    func isEnabled(_ kind: ChatKind) -> Bool {
        enabledKinds?.contains(kind) == true
    }
    
    /// Shows the change at once and the server's modes again if it refuses.
    func setEnabled(_ isEnabled: Bool, for kind: ChatKind) async {
        guard enabledKinds != nil, savingKinds.insert(kind).inserted else { return }
        
        if isEnabled {
            enabledKinds?.insert(kind)
        } else {
            enabledKinds?.remove(kind)
        }
        
        do {
            // Upstream keeps a mode for encrypted and for unencrypted rooms.
            for isEncrypted in [true, false] {
                try await notificationSettings.setDefaultRoomNotificationMode(isEncrypted: isEncrypted,
                                                                              isOneToOne: kind == .direct,
                                                                              mode: isEnabled ? .allMessages : .mentionsAndKeywordsOnly)
            }
        } catch {
            MXLog.error("Failed saving the default notification mode: \(error)")
            hasFailed = true
            needsLoading = true
        }
        
        savingKinds.remove(kind)
        if needsLoading {
            await load()
        }
    }
    
    /// Back to the screen after the alert.
    func dismissFailure() {
        hasFailed = false
    }
    
    // MARK: - Private
    
    /// Like upstream, different modes of encrypted and unencrypted rooms count as «all messages».
    private func loadIsEnabled(_ kind: ChatKind) async -> Bool {
        let encryptedMode = await notificationSettings.getDefaultRoomNotificationMode(isEncrypted: true, isOneToOne: kind == .direct)
        let unencryptedMode = await notificationSettings.getDefaultRoomNotificationMode(isEncrypted: false, isOneToOne: kind == .direct)
        return encryptedMode == .allMessages || unencryptedMode == .allMessages
    }
}

extension NotificationSettingsScreenViewState {
    /// Whether the last change of a switch is saved and read back. Upstream drops a change made before that.
    var isSettled: Bool {
        guard let settings, !applyingChange else { return false }
        return bindings.roomMentionsEnabled == (settings.roomMentionsEnabled ?? false)
            && bindings.invitationsEnabled == (settings.invitationsEnabled ?? false)
    }
}

extension NotificationTone {
    /// The name without «Element», which the bundled tones have in theirs.
    var selectTitle: String {
        switch (storageLocationRoot, filename) {
        case (.appBundle, NotificationTone.default.filename): SL10n.screenSelectNotificationSettingsSoundDefault
        case (.appBundle, "sound_01.caf"): SL10n.screenSelectNotificationSettingsSoundFade
        default: label
        }
    }
}
