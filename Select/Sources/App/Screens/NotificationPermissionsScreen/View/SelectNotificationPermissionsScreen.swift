//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Replaces the upstream `NotificationPermissionsScreen`.
struct SelectNotificationPermissionsScreen: View {
    @ObservedObject var context: NotificationPermissionsScreenViewModel.Context
    
    var body: some View {
        SelectStatusLayout(icon: .bellRinging,
                           title: SL10n.screenSelectNotificationsTitle,
                           message: SL10n.screenSelectNotificationsMessage,
                           topPadding: Spacing.s32,
                           buttonSpacing: Spacing.s8) {
            VStack(spacing: 0) {
                SelectIconNote(icon: .chatCircleText, text: SL10n.screenSelectNotificationsNewMessages, tint: .green)
                divider
                SelectIconNote(icon: .arrowBendUpLeft, text: SL10n.screenSelectNotificationsReplies, tint: .blue)
                divider
                SelectIconNote(icon: .userPlus, text: SL10n.screenSelectNotificationsJoinRequests, tint: .purple)
            }
            .selectCard(fill: .select.bgGrouped)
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
    
    private var divider: some View {
        SelectDivider()
            // Up to the text after the icon.
            .padding(.leading, Spacing.s16 + Spacing.s32 + Spacing.s10)
    }
}

// MARK: - Previews

struct SelectNotificationPermissionsScreen_Previews: PreviewProvider, TestablePreview {
    static let viewModel = NotificationPermissionsScreenViewModel(notificationService: NotificationServiceMock(.init()))
    
    static var previews: some View {
        SelectNotificationPermissionsScreen(context: viewModel.context)
    }
}
