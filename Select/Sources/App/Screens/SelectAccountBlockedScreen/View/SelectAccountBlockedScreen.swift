//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The account is blocked (Figma «Аккаунт заблокирован», 1:2240), shown at sign-in.
///
/// The backend answers `ACCOUNT_BLOCKED` without the date and reason, so the details card of the design isn't shown.
struct SelectAccountBlockedScreen: View {
    let supportURL: URL
    let termsURL: URL
    let onSignOut: () -> Void
    
    var body: some View {
        SelectStatusLayout(icon: .lockSimple,
                           tone: .danger,
                           title: SL10n.screenSelectAccountBlockedTitle,
                           message: SL10n.screenSelectAccountBlockedMessage,
                           termsURL: termsURL) {
            EmptyView()
        } buttons: {
            Link(destination: supportURL) {
                Label {
                    Text(SL10n.actionSelectContactSupport)
                } icon: {
                    SelectIconView(.chatCircleText, size: 20)
                }
            }
            .buttonStyle(.select(size: .medium, fillsWidth: true))
            
            Button(SL10n.actionSelectSignOut, action: onSignOut)
                .buttonStyle(.select(.secondary, size: .medium, fillsWidth: true))
                .accessibilityIdentifier(SelectA11yIdentifiers.accountBlockedSignOut)
        }
        .toolbarVisibility(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden()
    }
}

// MARK: - Previews

struct SelectAccountBlockedScreen_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        SelectAccountBlockedScreen(supportURL: "https://select.test/support",
                                   termsURL: "https://select.test/terms") { }
    }
}
