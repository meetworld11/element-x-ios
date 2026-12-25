//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// Why the user confirms themselves with a WhatsApp code.
enum SelectReauthPurpose {
    /// Resetting the encryption keys: the code stands in for the account password in Synapse UIA.
    case resetKeys
    /// Deleting the account (`DELETE /me`).
    case deleteAccount
}

enum SelectReauthCodeScreenViewModelAction: CustomStringConvertible {
    /// The one-time code for UIA or `DELETE /me`.
    case verified(reauthCode: String)
    
    var description: String {
        switch self {
        case .verified: "verified"
        }
    }
}

struct SelectReauthCodeScreenViewState: BindableState {
    let purpose: SelectReauthPurpose
    /// The number the code went to, once the profile has loaded.
    var phoneDisplayString: String?
    var isVerifying = false
    var error: SelectOTPScreenError?
    var resendCountdown = 0
    var bindings = SelectReauthCodeScreenViewStateBindings()
    
    var title: String {
        switch purpose {
        case .resetKeys: SL10n.screenSelectReauthResetKeysTitle
        case .deleteAccount: SL10n.screenSelectReauthDeleteAccountTitle
        }
    }
    
    var message: String {
        SL10n.screenSelectReauthMessage(phoneDisplayString?.selectNonBreaking ?? SL10n.screenSelectReauthYourNumber)
    }
    
    /// What the action destroys.
    var warning: String {
        switch purpose {
        case .resetKeys: SL10n.screenSelectReauthResetKeysWarning
        case .deleteAccount: SL10n.screenSelectReauthDeleteAccountWarning
        }
    }
    
    var resendCountdownString: String {
        Duration.seconds(resendCountdown).formatted(.time(pattern: .minuteSecond))
    }
}

struct SelectReauthCodeScreenViewStateBindings {
    var code = ""
    var alertInfo: AlertInfo<SelectOTPScreenAlert>?
}

enum SelectReauthCodeScreenViewAction {
    /// The screen is shown: sends the first code.
    case appeared
    case codeChanged
    case resend
}
