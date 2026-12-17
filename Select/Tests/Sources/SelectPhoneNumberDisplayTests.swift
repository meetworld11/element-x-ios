//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Testing

struct SelectPhoneNumberDisplayTests {
    @Test("A backend number is shown in groups, as in Figma",
          arguments: [("+79165550127", "+7 916 555-01-27"),
                      ("+7 916 555-01-27", "+7 916 555-01-27"),
                      ("+442071234567", "+44 2071234567"),
                      ("+998901234567", "+998901234567"),
                      ("not a phone", "not a phone")])
    func display(e164: String, expected: String) {
        #expect(SelectPhoneNumber.display(e164: e164) == expected)
    }
}
