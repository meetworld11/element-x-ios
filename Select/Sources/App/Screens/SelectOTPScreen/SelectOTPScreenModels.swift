//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

enum SelectOTPScreenViewModelAction: CustomStringConvertible {
    /// An existing user signed in to Matrix.
    case signedIn(UserSessionProtocol)
    /// A new number: registration continues with the token.
    case register(SelectRegistrationToken)
    case accountBlocked
    
    var description: String {
        switch self {
        case .signedIn: "signedIn"
        case .register: "register"
        case .accountBlocked: "accountBlocked"
        }
    }
}

struct SelectOTPScreenViewState: BindableState {
    static let codeLength = 6
    
    /// The number as people read it.
    let phoneDisplayString: String
    var isVerifying = false
    var error: SelectOTPScreenError?
    /// Seconds before another code may be requested; `0` shows the resend button.
    var resendCountdown: Int
    var bindings = SelectOTPScreenViewStateBindings()
    
    var digits: [Character?] {
        let code = Array(bindings.code)
        return (0..<Self.codeLength).map { $0 < code.count ? code[$0] : nil }
    }
    
    /// `0:45`.
    var resendCountdownString: String {
        Duration.seconds(resendCountdown).formatted(.time(pattern: .minuteSecond))
    }
}

struct SelectOTPScreenViewStateBindings {
    var code = ""
    var alertInfo: AlertInfo<SelectOTPScreenAlert>?
}

enum SelectOTPScreenError: Equatable {
    case invalidCode
    case codeExpired
    case rateLimited(minutes: Int)
    
    var message: String {
        switch self {
        case .invalidCode: SL10n.screenSelectOtpErrorInvalidCode
        case .codeExpired: SL10n.screenSelectOtpErrorCodeExpired
        case .rateLimited(let minutes): SL10n.screenSelectLoginErrorRateLimited(minutes)
        }
    }
}

enum SelectOTPScreenAlert {
    case serverUnavailable
    case signInFailed
}

enum SelectOTPScreenViewAction {
    case codeChanged
    case resend
}
