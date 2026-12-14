//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

// sourcery: AutoMockable
/// The Select backend API (`Select/Docs/backend-api.yaml`): sign-in by a WhatsApp code, profiles, cities, groups,
/// people, complaints and the superuser's administration.
///
/// The server enforces the rules; the client only hides what isn't available.
nonisolated protocol SelectAPIClientProtocol: Sendable {
    // MARK: Sign-in and registration
    
    func requestOTP(phone: String) async -> Result<SelectOTPChallenge, SelectAPIError>
    func otpStatus(requestID: String) async -> Result<SelectOTPStatus, SelectAPIError>
    func verifyOTP(requestID: String, code: String) async -> Result<SelectOTPVerification, SelectAPIError>
    func completeRegistration(_ request: SelectRegistrationRequest) async -> Result<SelectLoginToken, SelectAPIError>
    /// Sends a code to the current user's WhatsApp, for resetting the encryption keys and deleting the account.
    func requestReauth() async -> Result<SelectOTPChallenge, SelectAPIError>
    func verifyReauth(requestID: String, code: String) async -> Result<SelectReauthCode, SelectAPIError>
    
    // MARK: Profile
    
    func profile(userID: String) async -> Result<SelectProfile, SelectAPIError>
    func updateMyProfile(_ update: SelectProfileUpdate) async -> Result<SelectProfile, SelectAPIError>
    /// Deletes the account; afterwards the access token is invalid and the client signs out locally.
    func deleteMe(reauthCode: String) async -> Result<Void, SelectAPIError>
    func dmPolicy() async -> Result<SelectDMPolicy, SelectAPIError>
    func setDMPolicy(_ policy: SelectDMPolicy) async -> Result<SelectDMPolicy, SelectAPIError>
    /// The platform roles of known users; deleted and unknown users are left out.
    func roles(userIDs: [String]) async -> Result<[SelectUserRole], SelectAPIError>
    
    // MARK: Cities
    
    /// The visible cities; works without a session (registration).
    func cities() async -> Result<[SelectCity], SelectAPIError>
    func myCities() async -> Result<[String], SelectAPIError>
    func setMyCities(_ cityIDs: [String]) async -> Result<[String], SelectAPIError>
    
    // MARK: Groups
    
    func groups(cityID: String?, query: String?, cursor: String?, limit: Int?) async -> Result<SelectGroupPage, SelectAPIError>
    func createGroup(_ request: SelectCreateGroupRequest) async -> Result<SelectCreatedGroup, SelectAPIError>
    func group(id: String) async -> Result<SelectGroup, SelectAPIError>
    /// Moves a group to another city; its name, topic and cover are room state, changed through Matrix.
    func updateGroup(id: String, cityID: String) async -> Result<SelectGroup, SelectAPIError>
    /// The groups the current user is the admin of.
    func myGroups() async -> Result<[SelectGroupSummary], SelectAPIError>
    func myRequests() async -> Result<[SelectJoinRequest], SelectAPIError>
    
    // MARK: People
    
    func contactsConfiguration() async -> Result<SelectContactsConfiguration, SelectAPIError>
    func matchContacts(pepperVersion: Int, hashes: [String]) async -> Result<[SelectContactMatch], SelectAPIError>
    func searchPeople(query: String, limit: Int?) async -> Result<[SelectPersonResult], SelectAPIError>
    
    // MARK: Complaints
    
    /// Files a complaint and returns its ID.
    func createComplaint(_ complaint: SelectComplaintRequest, attachments: [SelectComplaintAttachmentUpload]) async -> Result<String, SelectAPIError>
    
    // MARK: Administration (superuser)
    
    func adminUsers(query: String?, role: SelectPlatformRole?, status: SelectAdminUserStatus?, cursor: String?, limit: Int?) async -> Result<SelectAdminUserPage, SelectAPIError>
    func adminUser(id: String) async -> Result<SelectAdminUser, SelectAPIError>
    func adminSetUserRole(userID: String, role: SelectSelfAssignedRole) async -> Result<SelectAdminUser, SelectAPIError>
    func adminBlockUser(id: String, reason: String) async -> Result<SelectAdminUser, SelectAPIError>
    func adminUnblockUser(id: String) async -> Result<SelectAdminUser, SelectAPIError>
    func adminComplaints(status: SelectComplaintStatus?, cursor: String?, limit: Int?) async -> Result<SelectComplaintPage, SelectAPIError>
    func adminComplaint(id: String) async -> Result<SelectComplaint, SelectAPIError>
    func adminUpdateComplaint(id: String, status: SelectComplaintStatus, resolution: String?) async -> Result<SelectComplaint, SelectAPIError>
    func adminComplaintAttachment(complaintID: String, attachmentID: String) async -> Result<Data, SelectAPIError>
    func adminAuditLog(actorID: String?, cursor: String?, limit: Int?) async -> Result<SelectAuditLogPage, SelectAPIError>
    func adminSettings() async -> Result<SelectPlatformSettings, SelectAPIError>
    func adminUpdateSettings(_ settings: SelectPlatformSettings) async -> Result<SelectPlatformSettings, SelectAPIError>
    func adminCities() async -> Result<[SelectAdminCity], SelectAPIError>
    func adminCreateCity(id: String, name: String, visible: Bool) async -> Result<SelectAdminCity, SelectAPIError>
    func adminUpdateCity(id: String, name: String?, visible: Bool?) async -> Result<SelectAdminCity, SelectAPIError>
    func adminAssignGroupAdmin(groupID: String, userID: String) async -> Result<Void, SelectAPIError>
    func adminRemoveGroupMember(groupID: String, userID: String, reason: String) async -> Result<Void, SelectAPIError>
    func adminShutdownRoom(roomID: String, reason: String) async -> Result<Void, SelectAPIError>
}
