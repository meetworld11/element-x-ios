//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// An operation of the Select backend contract (`Select/Docs/backend-api.yaml`); the raw value is its `operationId`.
///
/// Operations the client doesn't use are listed in `Select/Docs/contract-exclusions.txt` instead (AC-S2).
nonisolated enum SelectAPIOperation: String, CaseIterable, Sendable {
    case requestOTP = "requestOtp"
    case otpStatus = "getOtpStatus"
    case verifyOTP = "verifyOtp"
    case completeRegistration
    case requestReauth
    case verifyReauth
    case profile = "getUserProfile"
    case updateMyProfile
    case deleteMe
    case dmPolicy = "getMyDmPolicy"
    case setDMPolicy = "setMyDmPolicy"
    case roles = "getRoles"
    case cities = "listCities"
    case myCities = "getMyCities"
    case setMyCities
    case groups = "listGroups"
    case createGroup
    case group = "getGroup"
    case updateGroup
    case myGroups = "listMyGroups"
    case myRequests = "listMyRequests"
    case contactsConfiguration = "getContactsConfig"
    case matchContacts
    case searchPeople
    case createComplaint
    case adminUsers = "adminListUsers"
    case adminUser = "adminGetUser"
    case adminSetUserRole
    case adminBlockUser
    case adminUnblockUser
    case adminComplaints = "adminListComplaints"
    case adminComplaint = "adminGetComplaint"
    case adminUpdateComplaint
    case adminComplaintAttachment = "adminGetComplaintAttachment"
    case adminAuditLog = "adminListAuditLog"
    case adminSettings = "adminGetSettings"
    case adminUpdateSettings
    case adminCities = "adminListCities"
    case adminCreateCity
    case adminUpdateCity
    case adminAssignGroupAdmin
    case adminRemoveGroupMember
    case adminShutdownRoom
    
    var method: String {
        switch self {
        case .otpStatus, .profile, .dmPolicy, .roles, .cities, .myCities, .groups, .group, .myGroups, .myRequests,
             .contactsConfiguration, .searchPeople, .adminUsers, .adminUser, .adminComplaints, .adminComplaint,
             .adminComplaintAttachment, .adminAuditLog, .adminSettings, .adminCities:
            "GET"
        case .requestOTP, .verifyOTP, .completeRegistration, .requestReauth, .verifyReauth, .createGroup, .matchContacts,
             .createComplaint, .adminBlockUser, .adminUnblockUser, .adminCreateCity, .adminAssignGroupAdmin,
             .adminRemoveGroupMember, .adminShutdownRoom:
            "POST"
        case .setDMPolicy, .setMyCities, .adminSetUserRole:
            "PUT"
        case .updateMyProfile, .updateGroup, .adminUpdateComplaint, .adminUpdateSettings, .adminUpdateCity:
            "PATCH"
        case .deleteMe:
            "DELETE"
        }
    }
    
    /// The path as written in the contract, with `{name}` placeholders for path parameters.
    var pathTemplate: String {
        switch self {
        case .requestOTP: "/auth/otp/request"
        case .otpStatus: "/auth/otp/{requestId}/status"
        case .verifyOTP: "/auth/otp/verify"
        case .completeRegistration: "/registration/complete"
        case .requestReauth: "/auth/reauth/request"
        case .verifyReauth: "/auth/reauth/verify"
        case .profile: "/users/{userId}/profile"
        case .updateMyProfile: "/me/profile"
        case .deleteMe: "/me"
        case .dmPolicy, .setDMPolicy: "/me/dm-policy"
        case .roles: "/roles"
        case .cities: "/cities"
        case .myCities, .setMyCities: "/me/cities"
        case .groups, .createGroup: "/groups"
        case .group, .updateGroup: "/groups/{groupId}"
        case .myGroups: "/me/groups"
        case .myRequests: "/me/requests"
        case .contactsConfiguration: "/contacts/config"
        case .matchContacts: "/contacts/match"
        case .searchPeople: "/people/search"
        case .createComplaint: "/complaints"
        case .adminUsers: "/admin/users"
        case .adminUser: "/admin/users/{userId}"
        case .adminSetUserRole: "/admin/users/{userId}/role"
        case .adminBlockUser: "/admin/users/{userId}/block"
        case .adminUnblockUser: "/admin/users/{userId}/unblock"
        case .adminComplaints: "/admin/complaints"
        case .adminComplaint, .adminUpdateComplaint: "/admin/complaints/{complaintId}"
        case .adminComplaintAttachment: "/admin/complaints/{complaintId}/attachments/{attachmentId}"
        case .adminAuditLog: "/admin/audit-log"
        case .adminSettings, .adminUpdateSettings: "/admin/settings"
        case .adminCities, .adminCreateCity: "/admin/cities"
        case .adminUpdateCity: "/admin/cities/{cityId}"
        case .adminAssignGroupAdmin: "/admin/groups/{groupId}/admin"
        case .adminRemoveGroupMember: "/admin/groups/{groupId}/members/{userId}/remove"
        case .adminShutdownRoom: "/admin/rooms/{roomId}/shutdown"
        }
    }
    
    /// Whether the request carries the Matrix access token; sign-in and the city list work without a session.
    var requiresAuthentication: Bool {
        switch self {
        case .requestOTP, .otpStatus, .verifyOTP, .completeRegistration, .cities:
            false
        default:
            true
        }
    }
}
