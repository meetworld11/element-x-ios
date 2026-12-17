//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// A country the phone number can be from, with its calling code.
nonisolated struct SelectCountry: Hashable, Identifiable, Sendable {
    /// ISO 3166-1 alpha-2 region code.
    let id: String
    let dialCode: String
    
    /// The countries offered on the sign-in screen, Russia first.
    static let all: [SelectCountry] = [.init(id: "RU", dialCode: "7"),
                                       .init(id: "GB", dialCode: "44"),
                                       .init(id: "AE", dialCode: "971"),
                                       .init(id: "US", dialCode: "1"),
                                       .init(id: "BY", dialCode: "375"),
                                       .init(id: "DE", dialCode: "49"),
                                       .init(id: "KZ", dialCode: "7")]
    
    static let russia = all[0]
    
    /// The country of the phone's region, Russia when it isn't offered.
    static var current: SelectCountry {
        all.first { $0.id == Locale.current.region?.identifier } ?? russia
    }
    
    /// The country name in the user's language.
    var name: String {
        // The system's Russian name of the USA is the official one, too long for the list.
        id == "US" ? SL10n.commonSelectCountryUs : systemName
    }
    
    private var systemName: String {
        Locale.current.localizedString(forRegionCode: id) ?? id
    }
    
    var flag: String {
        id.unicodeScalars.compactMap { UnicodeScalar(127_397 + $0.value) }.map(String.init).joined()
    }
    
    /// Whether the country matches a search by name or calling code.
    func matches(_ query: String) -> Bool {
        let query = query.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return true }
        let digits = query.filter(\.isNumber)
        return [name, systemName].contains { $0.localizedCaseInsensitiveContains(query) } || (!digits.isEmpty && dialCode.hasPrefix(digits))
    }
}

/// A phone number split into the country and the national part, as the user enters it.
nonisolated struct SelectPhoneNumber: Equatable, Sendable {
    let country: SelectCountry
    /// The digits after the calling code.
    let nationalNumber: String
    
    init(country: SelectCountry, nationalNumber: String) {
        self.country = country
        self.nationalNumber = nationalNumber.filter(\.isNumber)
    }
    
    /// A number from the backend (`+79161234567`); `nil` for a calling code Select doesn't offer.
    init?(e164: String) {
        guard e164.hasPrefix("+") else { return nil }
        let digits = String(e164.dropFirst())
        guard let country = SelectCountry.all.filter({ digits.hasPrefix($0.dialCode) }).max(by: { $0.dialCode.count < $1.dialCode.count }) else {
            return nil
        }
        self.init(country: country, nationalNumber: String(digits.dropFirst(country.dialCode.count)))
    }
    
    /// Whether the national part has a valid length for the country.
    var isValid: Bool {
        let validLengths = country.dialCode == "7" ? 10...10 : 6...12
        return validLengths.contains(nationalNumber.count)
    }
    
    /// The number for the backend: `+79161234567`.
    var e164: String {
        "+\(country.dialCode)\(nationalNumber)"
    }
    
    /// The number for people: `+7 916 123-45-67`.
    var displayString: String {
        "+\(country.dialCode) \(Self.format(nationalNumber, country: country))"
    }
    
    /// A backend number for people (`+79161234567` → `+7 916 123-45-67`); unchanged for a calling code Select doesn't offer.
    static func display(e164: String) -> String {
        let compact = e164.filter { $0 == "+" || $0.isNumber }
        return SelectPhoneNumber(e164: compact)?.displayString ?? e164
    }
    
    /// Groups the digits of a national number as the user types: `916 123-45-67` for +7, otherwise unchanged digits.
    static func format(_ text: String, country: SelectCountry) -> String {
        let digits = String(text.filter(\.isNumber).prefix(country.dialCode == "7" ? 10 : 12))
        guard country.dialCode == "7" else { return digits }
        
        var result = ""
        for (index, digit) in digits.enumerated() {
            switch index {
            case 3: result += " "
            case 6, 8: result += "-"
            default: break
            }
            result.append(digit)
        }
        return result
    }
}
