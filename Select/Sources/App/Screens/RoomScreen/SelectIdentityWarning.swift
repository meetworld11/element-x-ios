//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// The warning about someone's new encryption keys: what the banner says and what its button does.
///
/// Until the user withdraws a verification that no longer holds, upstream doesn't let them write.
struct SelectIdentityWarning {
    let text: String
    let actionTitle: String
    let action: RoomScreenFooterViewAction
    
    init(_ details: RoomScreenFooterViewDetails) {
        switch details {
        case .pinViolation(let member, _):
            text = SL10n.screenSelectRoomKeysChanged(member.disambiguatedDisplayName ?? member.userID)
            actionTitle = SL10n.actionSelectGotIt
            action = .resolvePinViolation(userID: member.userID)
        case .verificationViolation(let member, _):
            text = SL10n.screenSelectRoomVerifiedKeysChanged(member.disambiguatedDisplayName ?? member.userID)
            actionTitle = SL10n.actionSelectWithdrawVerification
            action = .resolveVerificationViolation(userID: member.userID)
        }
    }
}
