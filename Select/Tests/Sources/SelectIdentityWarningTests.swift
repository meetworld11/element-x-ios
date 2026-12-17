//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Testing

struct SelectIdentityWarningTests {
    private let member = RoomMemberProxyMock(with: .init(userID: "@anna:select.test", membership: .join))
    
    @Test("New keys of someone not verified are accepted with one tap")
    func pinViolation() {
        let warning = SelectIdentityWarning(.pinViolation(member: member, learnMoreURL: "https://select.test"))
        
        #expect(warning.text == SL10n.screenSelectRoomKeysChanged("@anna:select.test"))
        #expect(warning.actionTitle == SL10n.actionSelectGotIt)
        guard case .resolvePinViolation("@anna:select.test") = warning.action else {
            Issue.record("Unexpected action: \(warning.action)")
            return
        }
    }
    
    @Test("New keys of someone verified ask to withdraw the verification")
    func verificationViolation() {
        let warning = SelectIdentityWarning(.verificationViolation(member: member, learnMoreURL: "https://select.test"))
        
        #expect(warning.text == SL10n.screenSelectRoomVerifiedKeysChanged("@anna:select.test"))
        #expect(warning.actionTitle == SL10n.actionSelectWithdrawVerification)
        guard case .resolveVerificationViolation("@anna:select.test") = warning.action else {
            Issue.record("Unexpected action: \(warning.action)")
            return
        }
    }
}
