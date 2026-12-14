//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

// The schemas of `Select/Docs/backend-api.yaml`. JSON keys are the property names with `ID` spelled `Id`
// (`SelectAPICoding`); `SelectAPIClientContractTests` decodes every contract example through these types.

// MARK: - Sign-in and registration

/// A code sent to WhatsApp (`OtpRequested`).
nonisolated struct SelectOTPChallenge: Codable, Equatable, Sendable {
    let requestID: String
    /// Seconds before another code may be requested.
    let resendAfter: Int
}

/// The delivery state of a code sent to WhatsApp.
nonisolated enum SelectOTPStatus: String, Codable, Equatable, Sendable {
    case pending
    case delivered
    /// The number has no WhatsApp: the client goes back to the phone screen.
    case notOnWhatsApp = "NOT_ON_WHATSAPP"
}

/// The result of a correct code: a known user signs in, a new number registers.
nonisolated enum SelectOTPVerification: Decodable, Equatable, Sendable {
    case login(SelectLoginToken)
    case registration(SelectRegistrationToken)
    
    private enum CodingKeys: String, CodingKey {
        case kind
    }
    
    init(from decoder: Decoder) throws {
        let kind = try decoder.container(keyedBy: CodingKeys.self).decode(String.self, forKey: .kind)
        switch kind {
        case "login":
            self = try .login(SelectLoginToken(from: decoder))
        case "registration":
            self = try .registration(SelectRegistrationToken(from: decoder))
        default:
            throw DecodingError.dataCorrupted(.init(codingPath: [CodingKeys.kind], debugDescription: "Unknown OTP verification kind \(kind)"))
        }
    }
}

/// A JWT for `Client.customLoginWithJwt` (`JwtLogin`).
nonisolated struct SelectLoginToken: Codable, Equatable, Sendable {
    let jwt: String
    let expiresIn: Int
}

/// Proof of a verified number for `completeRegistration`, kept in the keychain until it's used.
nonisolated struct SelectRegistrationToken: Codable, Equatable, Sendable {
    let registrationToken: String
    let expiresAt: Date
}

nonisolated enum SelectSelfAssignedRole: String, Codable, CaseIterable, Sendable {
    case model
    case manager
    case admin
}

nonisolated struct SelectConsent: Codable, Equatable, Sendable {
    nonisolated enum Kind: String, Codable, Sendable {
        case personalDataProcessing = "personal_data_processing"
        case phonePublication = "phone_publication"
    }
    
    let type: Kind
    let version: String
}

nonisolated struct SelectRegistrationRequest: Codable, Equatable, Sendable {
    let registrationToken: String
    let role: SelectSelfAssignedRole
    let nick: String
    let displayName: String
    let cityID: String
    let birthDate: SelectCalendarDate
    let consents: [SelectConsent]
}

/// A one-time code that stands in for a password in Synapse UIA and authorises `deleteMe`.
nonisolated struct SelectReauthCode: Codable, Equatable, Sendable {
    let reauthCode: String
    let expiresIn: Int
}

// MARK: - Profile

nonisolated enum SelectPlatformRole: String, Codable, CaseIterable, Sendable {
    case model
    case manager
    case admin
    case superuser
}

nonisolated enum SelectAccountStatus: String, Codable, Sendable {
    case active
    case blocked
}

nonisolated struct SelectProfile: Codable, Equatable, Sendable {
    let userID: String
    let phone: String
    let nick: String
    let cityID: String
    let role: SelectPlatformRole
    let status: SelectAccountStatus
    /// Whether the user's "who can message me" lets the current user start a DM; always `false` for oneself.
    let canMessage: Bool
}

/// The fields of `PATCH /me/profile`; `nil` leaves a field unchanged.
nonisolated struct SelectProfileUpdate: Codable, Equatable, Sendable {
    var nick: String?
    var cityID: String?
}

/// Who may start a DM with the user.
nonisolated enum SelectDMPolicy: String, Codable, Sendable {
    case everyone
    /// Only members of a shared group.
    case sharedGroups = "shared_groups"
    /// Only matched contacts (`matchContacts`).
    case contacts
}

nonisolated struct SelectUserRole: Codable, Equatable, Sendable {
    let userID: String
    let role: SelectPlatformRole
}

// MARK: - Cities

nonisolated struct SelectCity: Codable, Equatable, Sendable {
    let id: String
    let name: String
    let groupCount: Int
}

// MARK: - Groups

nonisolated enum SelectGroupKind: String, Codable, Sendable {
    /// Joined without a request.
    case open
    /// Joined by a request the group admin approves.
    case closed
}

/// The current user's relation to a group.
nonisolated enum SelectMyGroupStatus: String, Codable, Sendable {
    case none
    case knocked
    case invited
    case joined
    case rejected
    case withdrawn
    case removed
}

nonisolated struct SelectGroupSummary: Codable, Equatable, Sendable {
    let groupID: String
    let roomID: String
    let kind: SelectGroupKind
    let name: String
    let cityID: String
    var description: String?
    var cover: URL?
    let memberCount: Int
    let myStatus: SelectMyGroupStatus
}

nonisolated struct SelectGroup: Codable, Equatable, Sendable {
    let groupID: String
    let roomID: String
    let kind: SelectGroupKind
    let name: String
    let cityID: String
    var description: String?
    var cover: URL?
    let memberCount: Int
    let myStatus: SelectMyGroupStatus
    /// Why a request was rejected or the user removed.
    var reason: String?
    /// Requests and joins are refused before this time.
    var rejoinAllowedAt: Date?
    /// `nil` while the group has no admin.
    var adminUserID: String?
}

nonisolated struct SelectGroupPage: Codable, Equatable, Sendable {
    let groups: [SelectGroupSummary]
    /// `nil` on the last page.
    var nextCursor: String?
}

/// A new group; encryption and history visibility are the server's, not the client's (AC-C17).
nonisolated struct SelectCreateGroupRequest: Codable, Equatable, Sendable {
    let kind: SelectGroupKind
    let name: String
    let cityID: String
    var description: String?
    var cover: URL?
}

nonisolated struct SelectCreatedGroup: Codable, Equatable, Sendable {
    let groupID: String
    let roomID: String
}

/// A request to join a closed group ("My requests").
nonisolated struct SelectJoinRequest: Codable, Equatable, Sendable {
    nonisolated enum Status: String, Codable, Sendable {
        case knocked
        case invited
        case joined
        case rejected
        case withdrawn
    }
    
    let group: SelectGroupSummary
    let status: Status
    var reason: String?
    let updatedAt: Date
    var rejoinAllowedAt: Date?
}

// MARK: - People

/// The key for hashing phone numbers as `HMAC-SHA256(pepper, e164)`.
nonisolated struct SelectContactsConfiguration: Codable, Equatable, Sendable {
    let pepperVersion: Int
    let pepper: Data
}

nonisolated struct SelectContactMatch: Codable, Equatable, Sendable {
    let hash: String
    let userID: String
}

nonisolated struct SelectPersonResult: Codable, Equatable, Sendable {
    nonisolated enum Match: String, Codable, Sendable {
        case nick
        case sharedGroup = "shared_group"
        case contact
    }
    
    let userID: String
    let nick: String
    let role: SelectPlatformRole
    let matchedBy: Match
    let canMessage: Bool
}

// MARK: - Complaints

/// A decrypted message attached to a complaint: the server can't read E2EE rooms.
nonisolated struct SelectComplaintMessage: Codable, Equatable, Sendable {
    let eventID: String
    let senderID: String
    let sentAt: Date
    let body: String
}

/// A complaint about a message (with the room, the event and up to 10 earlier messages) or about a user.
nonisolated struct SelectComplaintRequest: Codable, Equatable, Sendable {
    let targetUserID: String
    var roomID: String?
    var eventID: String?
    let reason: String
    var comment: String?
    var messages: [SelectComplaintMessage]?
}

/// A file attached to a complaint: up to 5, 10 MB each.
nonisolated struct SelectComplaintAttachmentUpload: Equatable, Sendable {
    let data: Data
    let contentType: SelectAttachmentContentType
    let fileName: String
}

nonisolated enum SelectAttachmentContentType: String, Codable, Sendable {
    case jpeg = "image/jpeg"
    case png = "image/png"
    case mp4 = "video/mp4"
}

nonisolated enum SelectComplaintStatus: String, Codable, Sendable {
    case new
    case inReview = "in_review"
    case resolved
}

nonisolated struct SelectComplaintSummary: Codable, Equatable, Sendable {
    let complaintID: String
    let status: SelectComplaintStatus
    let authorID: String
    let targetUserID: String
    let reason: String
    let createdAt: Date
}

nonisolated struct SelectComplaintPage: Codable, Equatable, Sendable {
    let complaints: [SelectComplaintSummary]
    var nextCursor: String?
}

nonisolated struct SelectComplaint: Codable, Equatable, Sendable {
    nonisolated struct Attachment: Codable, Equatable, Sendable {
        let attachmentID: String
        let contentType: SelectAttachmentContentType
        let size: Int
    }
    
    let complaintID: String
    let status: SelectComplaintStatus
    let authorID: String
    let targetUserID: String
    let reason: String
    let createdAt: Date
    var roomID: String?
    var eventID: String?
    var comment: String?
    var resolution: String?
    let messages: [SelectComplaintMessage]
    let attachments: [Attachment]
}

// MARK: - Administration

nonisolated enum SelectAdminUserStatus: String, Codable, Sendable {
    case active
    case blocked
    case deleted
}

/// A user as the superuser sees them; a deleted user has no nick, phone or city.
nonisolated struct SelectAdminUser: Codable, Equatable, Sendable {
    let userID: String
    var nick: String?
    var phone: String?
    var cityID: String?
    let role: SelectPlatformRole
    let status: SelectAdminUserStatus
    var blockedReason: String?
    let createdAt: Date
}

nonisolated struct SelectAdminUserPage: Codable, Equatable, Sendable {
    let users: [SelectAdminUser]
    var nextCursor: String?
}

nonisolated struct SelectAuditEntry: Codable, Equatable, Sendable {
    let id: String
    let at: Date
    let actorID: String
    /// For example `user.block` or `complaint.view`.
    let action: String
    var targetID: String?
    var details: [String: SelectJSONValue]?
}

nonisolated struct SelectAuditLogPage: Codable, Equatable, Sendable {
    let entries: [SelectAuditEntry]
    var nextCursor: String?
}

/// Platform limits; in an update `nil` leaves a value unchanged.
nonisolated struct SelectPlatformSettings: Codable, Equatable, Sendable {
    var otpPerPhonePerHour: Int?
    var otpResendSeconds: Int?
    var otpMaxInvalidAttempts: Int?
    var otpBlockMinutes: Int?
    var otpPerIPPerHour: Int?
    var contactsMatchDailyLimit: Int?
    
    private enum CodingKeys: String, CodingKey {
        case otpPerPhonePerHour
        case otpResendSeconds
        case otpMaxInvalidAttempts
        case otpBlockMinutes
        case otpPerIPPerHour = "otpPerIpPerHour"
        case contactsMatchDailyLimit
    }
}

nonisolated struct SelectAdminCity: Codable, Equatable, Sendable {
    let id: String
    let name: String
    let groupCount: Int
    let visible: Bool
}

// MARK: - Response bodies wrapping a single value

nonisolated struct SelectOTPStatusResponse: Codable, Equatable, Sendable {
    let status: SelectOTPStatus
}

nonisolated struct SelectDMPolicyBody: Codable, Equatable, Sendable {
    let policy: SelectDMPolicy
}

nonisolated struct SelectRolesResponse: Codable, Equatable, Sendable {
    let roles: [SelectUserRole]
}

nonisolated struct SelectCitiesResponse: Codable, Equatable, Sendable {
    let cities: [SelectCity]
}

nonisolated struct SelectMyCitiesBody: Codable, Equatable, Sendable {
    let cityIDs: [String]
}

nonisolated struct SelectGroupsResponse: Codable, Equatable, Sendable {
    let groups: [SelectGroupSummary]
}

nonisolated struct SelectJoinRequestsResponse: Codable, Equatable, Sendable {
    let requests: [SelectJoinRequest]
}

nonisolated struct SelectContactMatchesResponse: Codable, Equatable, Sendable {
    let matches: [SelectContactMatch]
}

nonisolated struct SelectPeopleResponse: Codable, Equatable, Sendable {
    let results: [SelectPersonResult]
}

nonisolated struct SelectCreatedComplaint: Codable, Equatable, Sendable {
    let complaintID: String
}

nonisolated struct SelectAdminCitiesResponse: Codable, Equatable, Sendable {
    let cities: [SelectAdminCity]
}
