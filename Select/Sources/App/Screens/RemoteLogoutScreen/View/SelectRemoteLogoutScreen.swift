//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Replaces the upstream `RemoteLogoutScreen` (Figma «Сеанс завершён», 2041:2).
///
/// The SDK can't tell a blocked account from a revoked token, so the text is neutral; a blocked account sees
/// «Аккаунт заблокирован» at the next sign-in.
struct SelectRemoteLogoutScreen: View {
    @Bindable var context: RemoteLogoutScreenViewModel.Context
    let termsURL: URL
    
    var body: some View {
        SelectStatusLayout(icon: .lockSimple,
                           tone: .danger,
                           title: SL10n.screenSelectSignedOutTitle,
                           message: SL10n.screenSelectSignedOutMessage,
                           termsURL: termsURL) {
            EmptyView()
        } buttons: {
            Button {
                context.send(viewAction: .done)
            } label: {
                Label {
                    Text(SL10n.actionSelectSignInAgain)
                } icon: {
                    SelectIconView(.chatCircleText, size: 20)
                }
            }
            .buttonStyle(.select(fillsWidth: true))
            .accessibilityIdentifier(SelectA11yIdentifiers.signedOutSignIn)
        }
    }
}

// MARK: - Previews

struct SelectRemoteLogoutScreen_Previews: PreviewProvider, TestablePreview {
    static let viewModel = RemoteLogoutScreenViewModel(userSessionDetails: .init(userProfile: .mockAlice, unreadCount: 0, mediaProvider: MediaProviderMock(.init())))
    
    static var previews: some View {
        SelectRemoteLogoutScreen(context: viewModel.context, termsURL: "https://select.test/terms")
    }
}
