//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Replaces the upstream `NotificationSettingsScreen` (Figma «Настройки: уведомления» 2004:2).
///
/// Figma also has «Заявки в мои группы» and «Вибрация»: there's no push rule for the first, and iOS doesn't let apps
/// choose the second.
struct SelectNotificationSettingsScreen: View {
    @Environment(\.openURL) private var openURL
    @Bindable var context: NotificationSettingsScreenViewModel.Context
    /// The screen's own: the coordinator makes a new one on each of its updates.
    @State var model: SelectDefaultNotificationsModel
    @State private var isPickingTone = false
    
    var body: some View {
        SelectNestedScreen(parentTitle: context.viewState.isModallyPresented ? nil : SL10n.screenSelectTabSettings,
                           title: SL10n.screenSelectSettingsNotifications) {
            if context.viewState.showSystemNotificationsAlert {
                SelectWarningBanner(text: SL10n.screenSelectNotificationSettingsSystemOff,
                                    style: .card,
                                    action: .init(title: SL10n.actionSelectOpenSettings, perform: openSystemSettings))
            }
            if context.enableNotifications {
                messages
                if context.viewState.settings?.invitationsEnabled != nil {
                    SelectSectionHeader(title: SL10n.screenSelectNotificationSettingsRequests)
                    toggle(SL10n.screenSelectNotificationSettingsInvites, isOn: invitations)
                        .allowsHitTesting(context.viewState.isSettled)
                        .selectCard()
                }
                if context.viewState.customToneSelectionEnabled {
                    SelectSectionHeader(title: SL10n.screenSelectNotificationSettingsSound)
                    SelectListRow(title: SL10n.screenSelectNotificationSettingsSound,
                                  accessory: .detail(context.viewState.selectedAlertTone.selectTitle),
                                  minHeight: 48) { isPickingTone = true }
                        .selectCard()
                }
            } else {
                // Not in Figma: the only way back for who turned them off on the upstream screen.
                toggle(SL10n.screenSelectNotificationSettingsDevice, isOn: deviceNotifications)
                    .selectCard()
            }
        }
        .toolbar {
            if context.viewState.isModallyPresented {
                ToolbarItem(placement: .confirmationAction) {
                    SelectHeaderButton(title: SL10n.actionSelectDone) { context.send(viewAction: .close) }
                }
            }
        }
        .selectBottomSheet(isPresented: $isPickingTone) {
            SelectTonePicker(context: context) { isPickingTone = false }
        }
        .alert(item: $context.alertInfo)
        .alert(SL10n.screenSelectGroupManagementFailed, isPresented: hasFailed) {
            Button(SL10n.actionSelectDone) { }
        }
        .task { await model.load() }
    }
    
    private var messages: some View {
        VStack(alignment: .leading, spacing: Spacing.s16) {
            SelectSectionHeader(title: SL10n.screenSelectNotificationSettingsMessages)
            VStack(spacing: 0) {
                chatToggle(SL10n.screenSelectNotificationSettingsDirect, kind: .direct)
                chatToggle(SL10n.screenSelectNotificationSettingsGroups, kind: .group)
                if context.viewState.settings?.roomMentionsEnabled != nil {
                    toggle(SL10n.screenSelectNotificationSettingsMentions, isOn: groupMentions)
                        .allowsHitTesting(context.viewState.isSettled)
                }
            }
            .selectCard()
            Text(SL10n.screenSelectNotificationSettingsMessagesFootnote)
                .font(.select.captionMedium)
                .foregroundStyle(.select.textSecondary)
                .padding(.horizontal, Spacing.s4)
        }
    }
    
    private func chatToggle(_ title: String, kind: SelectDefaultNotificationsModel.ChatKind) -> some View {
        toggle(title, isOn: Binding { model.isEnabled(kind) } set: { isOn in
            Task { await model.setEnabled(isOn, for: kind) }
        })
        .disabled(model.enabledKinds == nil)
        .allowsHitTesting(!model.savingKinds.contains(kind))
    }
    
    private func toggle(_ title: String, isOn: Binding<Bool>) -> some View {
        SelectListRow(title: title, accessory: .toggle(isOn), minHeight: 48)
    }
    
    // MARK: - Bindings
    
    private var deviceNotifications: Binding<Bool> {
        // The view model flips the setting itself and publishes it.
        Binding { context.enableNotifications } set: { _ in context.send(viewAction: .changedEnableNotifications) }
    }
    
    private var groupMentions: Binding<Bool> {
        Binding { context.roomMentionsEnabled } set: { isOn in
            context.roomMentionsEnabled = isOn
            context.send(viewAction: .roomMentionChanged)
        }
    }
    
    private var invitations: Binding<Bool> {
        Binding { context.invitationsEnabled } set: { isOn in
            context.invitationsEnabled = isOn
            context.send(viewAction: .invitationsChanged)
        }
    }
    
    private var hasFailed: Binding<Bool> {
        Binding { model.hasFailed } set: { _ in model.dismissFailure() }
    }
    
    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openNotificationSettingsURLString) else { return }
        openURL(url)
    }
}

/// The sound of a notification; choosing one plays it.
private struct SelectTonePicker: View {
    let context: NotificationSettingsScreenViewModel.Context
    let onDone: () -> Void
    
    var body: some View {
        SelectBottomSheet(title: SL10n.screenSelectNotificationSettingsSound, titleFont: .select.titleSection, horizontalPadding: Spacing.s16) {
            VStack(spacing: 0) {
                ForEach(context.viewState.availableCustomTones + NotificationToneManager.allDefaultAlerts, id: \.self) { tone in
                    SelectListRow(title: tone.selectTitle,
                                  accessory: .radio(isSelected: tone == context.viewState.selectedAlertTone),
                                  minHeight: 48) {
                        context.send(viewAction: .selectAlertTone(tone))
                    }
                }
            }
            .selectCard()
            Button(SL10n.actionSelectDone, action: onDone)
                .buttonStyle(.select(fillsWidth: true))
        }
    }
}

// MARK: - Previews

struct SelectNotificationSettingsScreen_Previews: PreviewProvider, TestablePreview {
    static let viewModel = makeViewModel()
    static let systemOffViewModel = makeViewModel(isAuthorized: false)
    static let deviceOffViewModel = makeViewModel(isEnabled: false)
    
    static var previews: some View {
        screen(viewModel)
            .snapshotPreferences(expect: viewModel.context.observe(\.viewState.settings).map { $0 != nil })
            .previewDisplayName("Notifications")
        screen(systemOffViewModel, enabledKinds: [.direct])
            .snapshotPreferences(expect: systemOffViewModel.context.observe(\.viewState.showSystemNotificationsAlert))
            .previewDisplayName("Off in the system")
        screen(deviceOffViewModel)
            .previewDisplayName("Off on the device")
    }
    
    static func screen(_ viewModel: NotificationSettingsScreenViewModel,
                       enabledKinds: Set<SelectDefaultNotificationsModel.ChatKind> = [.direct, .group]) -> some View {
        let notificationSettings = NotificationSettingsProxyMock(with: .init())
        notificationSettings.getDefaultRoomNotificationModeIsEncryptedIsOneToOneClosure = { _, isOneToOne in
            enabledKinds.contains(isOneToOne ? .direct : .group) ? .allMessages : .mentionsAndKeywordsOnly
        }
        return NavigationStack {
            SelectNotificationSettingsScreen(context: viewModel.context,
                                             model: SelectDefaultNotificationsModel(notificationSettings: notificationSettings, enabledKinds: enabledKinds))
        }
    }
    
    static func makeViewModel(isAuthorized: Bool = true, isEnabled: Bool = true) -> NotificationSettingsScreenViewModel {
        let notificationCenter = UserNotificationCenterMock()
        notificationCenter.authorizationStatusReturnValue = isAuthorized ? .authorized : .denied
        let userSettings = UserSettings.mock()
        userSettings.account.enableNotifications = isEnabled
        let viewModel = NotificationSettingsScreenViewModel(userSettings: userSettings,
                                                            userNotificationCenter: notificationCenter,
                                                            notificationToneManager: NotificationToneManagerMock(.init()),
                                                            notificationSettingsProxy: NotificationSettingsProxyMock(with: .init()),
                                                            userIndicatorController: UserIndicatorControllerMock(),
                                                            isModallyPresented: false)
        viewModel.fetchInitialContent()
        return viewModel
    }
}
