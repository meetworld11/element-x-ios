//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Foundation
import Testing

struct SelectAPICodingTests {
    @Test(arguments: [("userId", "userID"), ("cityIds", "cityIDs"), ("adminUserId", "adminUserID"), ("id", "id"),
                      ("identity", "identity"), ("Idea", "Idea"), ("otpPerIpPerHour", "otpPerIpPerHour")])
    func idIsSpelledTheSwiftWay(wire: String, swift: String) {
        #expect(SelectAPICoding.convertedKey(wire, from: "Id", to: "ID") == swift)
        #expect(SelectAPICoding.convertedKey(swift, from: "ID", to: "Id") == wire)
    }
    
    @Test
    func datesDecodeWithAndWithoutFractionalSeconds() throws {
        let decoder = SelectAPICoding.makeDecoder()
        let whole = try decoder.decode(SelectRegistrationToken.self, from: Data(#"{"registrationToken":"t","expiresAt":"2026-12-15T10:00:00Z"}"#.utf8))
        let fractional = try decoder.decode(SelectRegistrationToken.self, from: Data(#"{"registrationToken":"t","expiresAt":"2026-12-15T10:00:00.250+00:00"}"#.utf8))
        
        #expect(whole.expiresAt == Date(timeIntervalSince1970: 1_797_328_800))
        #expect(fractional.expiresAt == Date(timeIntervalSince1970: 1_797_328_800.25))
        #expect(throws: DecodingError.self) {
            try decoder.decode(SelectRegistrationToken.self, from: Data(#"{"registrationToken":"t","expiresAt":"tomorrow"}"#.utf8))
        }
    }
    
    @Test
    func calendarDateIsAPlainDay() throws {
        let date = SelectCalendarDate(year: 1999, month: 4, day: 12)
        
        #expect(try SelectAPICoding.makeEncoder().encode([date]) == Data(#"["1999-04-12"]"#.utf8))
        #expect(try JSONDecoder().decode([SelectCalendarDate].self, from: Data(#"["1999-04-12"]"#.utf8)) == [date])
        #expect(date < SelectCalendarDate(year: 1999, month: 5, day: 1))
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode([SelectCalendarDate].self, from: Data(#"["12.04.1999"]"#.utf8))
        }
    }
    
    @Test
    func jsonValueRoundTrips() throws {
        let json = #"{"array":[1.5,"a",null],"flag":true,"nested":{"count":2}}"#
        
        let value = try JSONDecoder().decode(SelectJSONValue.self, from: Data(json.utf8))
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        
        #expect(value == .object(["array": .array([.number(1.5), .string("a"), .null]), "flag": .bool(true), "nested": .object(["count": .number(2)])]))
        #expect(try String(decoding: encoder.encode(value), as: UTF8.self) == json)
    }
    
    @Test
    func errorCodesKeepTheirWireSpelling() {
        #expect(SelectAPIErrorCode(rawValue: "NICK_TAKEN") == .nickTaken)
        #expect(SelectAPIErrorCode.nickTaken.rawValue == "NICK_TAKEN")
        #expect(SelectAPIErrorCode(rawValue: "BRAND_NEW") == .unknown("BRAND_NEW"))
        #expect(SelectAPIErrorCode.unknown("BRAND_NEW").rawValue == "BRAND_NEW")
    }
    
    @Test
    func otpVerificationNeedsAKnownKind() {
        #expect(throws: DecodingError.self) {
            try SelectAPICoding.makeDecoder().decode(SelectOTPVerification.self, from: Data(#"{"kind":"magic"}"#.utf8))
        }
    }
}
