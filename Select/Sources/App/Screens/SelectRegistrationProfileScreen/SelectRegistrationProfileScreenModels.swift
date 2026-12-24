//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

enum SelectRegistrationProfileScreenViewModelAction: CustomStringConvertible {
    /// Registered and signed in; `avatar` is uploaded once the session runs.
    case signedIn(UserSessionProtocol, role: SelectPlatformRole, avatar: Data?)
    /// The registration token is no longer valid: the number has to be verified again.
    case registrationExpired
    
    var description: String {
        switch self {
        case .signedIn: "signedIn"
        case .registrationExpired: "registrationExpired"
        }
    }
}

struct SelectRegistrationProfileScreenViewState: BindableState {
    /// Registration needs this age.
    static let minimumAge = 18
    
    var cities: [SelectCity] = []
    var isSubmitting = false
    var isNickTaken = false
    /// The date the age is counted at.
    let today: SelectCalendarDate
    let termsURL: URL
    var bindings = SelectRegistrationProfileScreenViewStateBindings()
    
    var city: SelectCity? {
        cities.first { $0.id == bindings.cityID }
    }
    
    var isUnderage: Bool {
        guard let birthDate = bindings.birthDate else { return false }
        return birthDate.adding(years: Self.minimumAge) > today
    }
    
    var isNickValid: Bool {
        bindings.nick.range(of: "^[a-z0-9_.]{3,32}$", options: .regularExpression) != nil
    }
    
    var canContinue: Bool {
        !isSubmitting
            && !bindings.displayName.trimmingCharacters(in: .whitespaces).isEmpty
            && isNickValid && !isNickTaken
            && city != nil
            && bindings.birthDate != nil && !isUnderage
            && bindings.acceptsTerms && bindings.acceptsPersonalData
    }
}

struct SelectRegistrationProfileScreenViewStateBindings {
    var displayName = ""
    var nick = ""
    var cityID: String?
    var birthDate: SelectCalendarDate?
    var avatar: Data?
    var acceptsTerms = false
    var acceptsPersonalData = false
    var isCityPickerPresented = false
    var isBirthDatePickerPresented = false
    var alertInfo: AlertInfo<SelectRegistrationProfileScreenAlert>?
    
    /// The nick as people write it, with «@»; the backend takes it without.
    var nickText: String {
        get { nick.isEmpty ? "" : "@\(nick)" }
        set { nick = newValue.filter { $0 != "@" } }
    }
}

enum SelectRegistrationProfileScreenAlert {
    case failed
}

enum SelectRegistrationProfileScreenViewAction {
    case nickChanged
    case `continue`
}

extension SelectCalendarDate {
    init(_ date: Date, calendar: Calendar = .current) {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        self.init(year: components.year ?? 0, month: components.month ?? 1, day: components.day ?? 1)
    }
    
    func adding(years: Int) -> SelectCalendarDate {
        SelectCalendarDate(year: year + years, month: month, day: day)
    }
    
    /// `14.03.1997`.
    var displayString: String {
        String(format: "%02d.%02d.%04d", day, month, year)
    }
    
    func date(calendar: Calendar = .current) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day)) ?? .now
    }
}
