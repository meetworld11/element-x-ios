//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

extension SelectAPIClientMock {
    /// A backend state for unit and UI tests; every answer is an example of the contract (`SelectContract`).
    enum Scenario {
        /// A known number: the code signs in.
        case existingUser
        /// An unknown number: the code leads to registration.
        case newUser
        /// Too many codes requested: `RATE_LIMITED` with `retryAfter`.
        case otpRateLimited
        /// The number has no WhatsApp.
        case notOnWhatsApp
        /// The account is blocked: `ACCOUNT_BLOCKED` on sign-in, the profile, my cities and a group.
        case blocked
        /// The group refused the user, who can't ask again until `rejoinAllowedAt`.
        case rejoinCooldown
    }
    
    /// A mock that answers every call with the `default` contract example, then applies `scenario`.
    convenience init(_ scenario: Scenario) {
        self.init()
        answerWithDefaultExamples()
        
        switch scenario {
        case .existingUser:
            verifyOTPRequestIDCodeReturnValue = .success(SelectContract.response(of: .verifyOTP, example: "existingUser"))
        case .newUser:
            verifyOTPRequestIDCodeReturnValue = .success(SelectContract.response(of: .verifyOTP, example: "newUser"))
        case .otpRateLimited:
            requestOTPPhoneReturnValue = .failure(SelectContract.error(of: .requestOTP, status: 429, example: "otpRateLimited"))
        case .notOnWhatsApp:
            otpStatusRequestIDReturnValue = .success(SelectContract.response(SelectOTPStatusResponse.self, of: .otpStatus, example: "notOnWhatsApp").status)
        case .blocked:
            let blocked = SelectContract.error(of: .verifyOTP, status: 403, example: "blocked")
            verifyOTPRequestIDCodeReturnValue = .failure(blocked)
            profileUserIDReturnValue = .failure(blocked)
            myCitiesReturnValue = .failure(blocked)
            groupIdReturnValue = .failure(blocked)
        case .rejoinCooldown:
            groupIdReturnValue = .success(SelectContract.response(of: .group, example: "rejoinCooldown"))
        }
    }
    
    private func answerWithDefaultExamples() {
        requestOTPPhoneReturnValue = .success(SelectContract.response(of: .requestOTP, status: 202))
        otpStatusRequestIDReturnValue = .success(SelectContract.response(SelectOTPStatusResponse.self, of: .otpStatus, example: "delivered").status)
        verifyOTPRequestIDCodeReturnValue = .success(SelectContract.response(of: .verifyOTP, example: "existingUser"))
        completeRegistrationReturnValue = .success(SelectContract.response(of: .completeRegistration))
        requestReauthReturnValue = .success(SelectContract.response(of: .requestReauth, status: 202))
        verifyReauthRequestIDCodeReturnValue = .success(SelectContract.response(of: .verifyReauth))
        
        profileUserIDReturnValue = .success(SelectContract.response(of: .profile))
        updateMyProfileReturnValue = .success(SelectContract.response(of: .updateMyProfile))
        deleteMeReauthCodeReturnValue = .success(())
        dmPolicyReturnValue = .success(SelectContract.response(SelectDMPolicyBody.self, of: .dmPolicy).policy)
        setDMPolicyReturnValue = .success(SelectContract.response(SelectDMPolicyBody.self, of: .setDMPolicy, example: "contacts").policy)
        rolesUserIDsReturnValue = .success(SelectContract.response(SelectRolesResponse.self, of: .roles).roles)
        
        citiesReturnValue = .success(SelectContract.response(SelectCitiesResponse.self, of: .cities).cities)
        myCitiesReturnValue = .success(SelectContract.response(SelectMyCitiesBody.self, of: .myCities).cityIDs)
        setMyCitiesReturnValue = .success(SelectContract.response(SelectMyCitiesBody.self, of: .setMyCities).cityIDs)
        
        groupsCityIDQueryCursorLimitReturnValue = .success(SelectContract.response(of: .groups))
        createGroupReturnValue = .success(SelectContract.response(of: .createGroup, status: 201))
        groupIdReturnValue = .success(SelectContract.response(of: .group, example: "joinable"))
        updateGroupIdCityIDReturnValue = .success(SelectContract.response(of: .updateGroup))
        myGroupsReturnValue = .success(SelectContract.response(SelectGroupsResponse.self, of: .myGroups, example: "empty").groups)
        myRequestsReturnValue = .success(SelectContract.response(SelectJoinRequestsResponse.self, of: .myRequests).requests)
        
        contactsConfigurationReturnValue = .success(SelectContract.response(of: .contactsConfiguration))
        matchContactsPepperVersionHashesReturnValue = .success(SelectContract.response(SelectContactMatchesResponse.self, of: .matchContacts).matches)
        searchPeopleQueryLimitReturnValue = .success(SelectContract.response(SelectPeopleResponse.self, of: .searchPeople).results)
        createComplaintAttachmentsReturnValue = .success(SelectContract.response(SelectCreatedComplaint.self, of: .createComplaint, status: 201).complaintID)
        
        adminUsersQueryRoleStatusCursorLimitReturnValue = .success(SelectContract.response(of: .adminUsers))
        adminUserIdReturnValue = .success(SelectContract.response(of: .adminUser, example: "blocked"))
        adminSetUserRoleUserIDRoleReturnValue = .success(SelectContract.response(of: .adminSetUserRole, example: "blocked"))
        adminBlockUserIdReasonReturnValue = .success(SelectContract.response(of: .adminBlockUser, example: "blocked"))
        adminUnblockUserIdReturnValue = .success(SelectContract.response(of: .adminUnblockUser, example: "blocked"))
        adminComplaintsStatusCursorLimitReturnValue = .success(SelectContract.response(of: .adminComplaints))
        adminComplaintIdReturnValue = .success(SelectContract.response(of: .adminComplaint))
        adminUpdateComplaintIdStatusResolutionReturnValue = .success(SelectContract.response(of: .adminUpdateComplaint))
        adminComplaintAttachmentComplaintIDAttachmentIDReturnValue = .success(Data())
        adminAuditLogActorIDCursorLimitReturnValue = .success(SelectContract.response(of: .adminAuditLog))
        adminSettingsReturnValue = .success(SelectContract.response(of: .adminSettings))
        adminUpdateSettingsReturnValue = .success(SelectContract.response(of: .adminUpdateSettings))
        adminCitiesReturnValue = .success(SelectContract.response(SelectAdminCitiesResponse.self, of: .adminCities).cities)
        adminCreateCityIdNameVisibleReturnValue = .success(SelectContract.response(of: .adminCreateCity, status: 201))
        adminUpdateCityIdNameVisibleReturnValue = .success(SelectContract.response(of: .adminUpdateCity))
        adminAssignGroupAdminGroupIDUserIDReturnValue = .success(())
        adminRemoveGroupMemberGroupIDUserIDReasonReturnValue = .success(())
        adminShutdownRoomRoomIDReasonReturnValue = .success(())
    }
}

extension SelectAPIClientFactory {
    /// Hands out `client` for every user and for sign-in.
    static func mock(_ client: SelectAPIClientProtocol) -> SelectAPIClientFactory {
        SelectAPIClientFactory { _ in client }
    }
}
