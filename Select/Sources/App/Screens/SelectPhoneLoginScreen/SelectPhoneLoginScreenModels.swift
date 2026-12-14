//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

enum SelectPhoneLoginScreenViewModelAction: CustomStringConvertible {
    /// WhatsApp received a code for `phoneNumber`.
    case codeSent(phoneNumber: SelectPhoneNumber, challenge: SelectOTPChallenge)
    
    var description: String {
        switch self {
        case .codeSent: "codeSent"
        }
    }
}

struct SelectPhoneLoginScreenViewState: BindableState {
    var isLoading = false
    var error: SelectPhoneLoginScreenError?
    /// The terms of service linked from the footer.
    let termsURL: URL
    var bindings = SelectPhoneLoginScreenViewStateBindings()
    
    var phoneNumber: SelectPhoneNumber? {
        let phoneNumber = SelectPhoneNumber(country: bindings.country, nationalNumber: bindings.nationalNumber)
        return phoneNumber.isValid ? phoneNumber : nil
    }
    
    var canRequestCode: Bool {
        !isLoading && phoneNumber != nil
    }
    
    var countries: [SelectCountry] {
        SelectCountry.all.filter { $0.matches(bindings.countrySearch) }
    }
}

struct SelectPhoneLoginScreenViewStateBindings {
    var country = SelectCountry.russia
    var nationalNumber = ""
    var isCountryPickerPresented = false
    var countrySearch = ""
    var alertInfo: AlertInfo<SelectPhoneLoginScreenAlert>?
}

/// An error shown under the phone field.
enum SelectPhoneLoginScreenError: Equatable {
    case notOnWhatsApp
    case invalidNumber
    /// Too many codes; another one in `minutes`.
    case rateLimited(minutes: Int)
    
    var message: String {
        switch self {
        case .notOnWhatsApp: SL10n.screenSelectLoginErrorNotOnWhatsapp
        case .invalidNumber: SL10n.screenSelectLoginErrorInvalidNumber
        case .rateLimited(let minutes): SL10n.screenSelectLoginErrorRateLimited(minutes)
        }
    }
}

enum SelectPhoneLoginScreenAlert {
    case serverUnavailable
}

enum SelectPhoneLoginScreenViewAction {
    case requestCode
    case selectCountry(SelectCountry)
    case numberChanged
}
