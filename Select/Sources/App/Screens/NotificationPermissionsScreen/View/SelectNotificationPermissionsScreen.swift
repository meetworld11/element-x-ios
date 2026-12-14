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
        SelectStatusLayout(icon: .bell,
                           title: SL10n.screenSelectNotificationsTitle,
                           message: SL10n.screenSelectNotificationsMessage) {
            VStack(spacing: 0) {
                row(.chatCircleText, SL10n.screenSelectNotificationsNewMessages)
                divider
                row(.arrowBendUpLeft, SL10n.screenSelectNotificationsReplies)
                divider
                row(.userPlus, SL10n.screenSelectNotificationsJoinRequests)
            }
            .background(.select.bgCard, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .strokeBorder(Color.select.borderDivider, lineWidth: 1)
            }
        } buttons: {
            Button(SL10n.actionSelectContinue) {
                context.send(viewAction: .enable)
            }
            .buttonStyle(.select(fillsWidth: true))
            .accessibilityIdentifier(SelectA11yIdentifiers.notificationsEnable)
            
            Button(SL10n.actionSelectNotNow) {
                context.send(viewAction: .notNow)
            }
            .buttonStyle(.select(.text, fillsWidth: true))
            .accessibilityIdentifier(SelectA11yIdentifiers.notificationsNotNow)
        }
        .navigationBarBackButtonHidden()
    }
    
    private var divider: some View {
        Rectangle()
            .fill(.select.borderDivider)
            .frame(height: 1)
    }
    
    private func row(_ icon: SelectIcon, _ title: String) -> some View {
        HStack(spacing: Spacing.s12) {
            SelectIconView(icon, size: 18)
                .foregroundStyle(.select.accent)
                .frame(width: 32, height: 32)
                .background(.select.bgSecondary, in: Circle())
            Text(title)
                .font(.select.body)
                .foregroundStyle(.select.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, Spacing.s12)
        .frame(minHeight: 56)
    }
}

// MARK: - Previews

struct SelectNotificationPermissionsScreen_Previews: PreviewProvider, TestablePreview {
    static let viewModel = NotificationPermissionsScreenViewModel(notificationService: NotificationServiceMock(.init()))
    
    static var previews: some View {
        SelectNotificationPermissionsScreen(context: viewModel.context)
    }
}
