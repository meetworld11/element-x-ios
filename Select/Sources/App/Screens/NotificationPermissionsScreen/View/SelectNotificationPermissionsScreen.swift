//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Replaces the upstream `NotificationPermissionsScreen` (Figma «Уведомления», 1:2461).
struct SelectNotificationPermissionsScreen: View {
    @ObservedObject var context: NotificationPermissionsScreenViewModel.Context
    
    var body: some View {
        SelectStatusLayout(icon: .bellRinging,
                           title: SL10n.screenSelectNotificationsTitle,
                           message: SL10n.screenSelectNotificationsMessage,
                           topPadding: Spacing.s32,
                           buttonSpacing: Spacing.s8) {
            VStack(spacing: 0) {
                row(.chatCircleText, SL10n.screenSelectNotificationsNewMessages)
                SelectDivider()
                row(.arrowBendUpLeft, SL10n.screenSelectNotificationsReplies)
                SelectDivider()
                row(.userPlus, SL10n.screenSelectNotificationsJoinRequests)
            }
            .selectCard()
        } buttons: {
            Button(SL10n.actionSelectContinue) {
                context.send(viewAction: .enable)
            }
            .buttonStyle(.select(size: .medium, fillsWidth: true))
            .accessibilityIdentifier(SelectA11yIdentifiers.notificationsEnable)
            
            Button(SL10n.actionSelectNotNow) {
                context.send(viewAction: .notNow)
            }
            .buttonStyle(.select(.text, size: .medium, fillsWidth: true, isEmphasized: true))
            .accessibilityIdentifier(SelectA11yIdentifiers.notificationsNotNow)
        }
        .navigationBarBackButtonHidden()
    }
    
    private func row(_ icon: SelectIcon, _ title: String) -> some View {
        SelectIconNote(icon: icon, text: title, fill: .select.bgSecondary)
    }
}

// MARK: - Previews

struct SelectNotificationPermissionsScreen_Previews: PreviewProvider, TestablePreview {
    static let viewModel = NotificationPermissionsScreenViewModel(notificationService: NotificationServiceMock(.init()))
    
    static var previews: some View {
        SelectNotificationPermissionsScreen(context: viewModel.context)
    }
}
