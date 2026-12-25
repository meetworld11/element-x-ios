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
    
    /// A number of the country, shown in the empty field.
    var numberExample: String {
        SelectPhoneNumber.format(bindings.country.exampleNumber, country: bindings.country)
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

private extension SelectCountry {
    var exampleNumber: String {
        switch id {
        case "GB": "7400123456"
        case "AE": "501234567"
        case "US": "2015550123"
        case "BY": "291234567"
        case "DE": "15123456789"
        case "KZ": "7010000000"
        default: "9000000000"
        }
    }
}
