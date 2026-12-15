//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Replaces the upstream `EncryptionResetPasswordScreen`: Select accounts have no password, so a WhatsApp code
/// confirms the reset and its one-time reauth code goes into the upstream password field (UIA).
struct SelectEncryptionResetPasswordScreen: View {
    let context: EncryptionResetPasswordScreenViewModel.Context
    @State var reauthViewModel: SelectReauthCodeScreenViewModel
    
    var body: some View {
        SelectReauthCodeScreen(context: reauthViewModel.context)
            .onReceive(reauthViewModel.actionsPublisher) { action in
                switch action {
                case .verified(let reauthCode):
                    Self.submit(reauthCode, to: context)
                }
            }
    }
    
    /// Hands the reauth code to the upstream reset as the password.
    static func submit(_ reauthCode: String, to context: EncryptionResetPasswordScreenViewModel.Context) {
        context.password = reauthCode
        context.send(viewAction: .submit)
    }
}
