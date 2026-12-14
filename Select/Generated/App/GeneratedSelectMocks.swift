// Generated using Sourcery 2.4.1 — https://github.com/krzysztofzablocki/Sourcery
// DO NOT EDIT

// swiftlint:disable all
@preconcurrency import Combine
@preconcurrency import SwiftUI

@preconcurrency import MatrixRustSDK

import AnalyticsEvents
import AVFoundation
import CallKit
import ElementCall
import Foundation
import LocalAuthentication
import Photos

nonisolated class SelectAPIClientMock: SelectAPIClientProtocol, @unchecked Sendable {

    //MARK: - requestOTP

    private let requestOTPPhoneCallsCountLock = NSLock()
    private nonisolated(unsafe) var requestOTPPhoneUnderlyingCallsCount = 0
    var requestOTPPhoneCallsCount: Int {
        get { requestOTPPhoneCallsCountLock.withLock { requestOTPPhoneUnderlyingCallsCount } }
        set { requestOTPPhoneCallsCountLock.withLock { requestOTPPhoneUnderlyingCallsCount = newValue } }
    }
    var requestOTPPhoneCalled: Bool {
        return requestOTPPhoneCallsCount > 0
    }
    private let requestOTPPhoneReceivedPhoneLock = NSLock()
    private nonisolated(unsafe) var requestOTPPhoneUnderlyingReceivedPhone: String?
    var requestOTPPhoneReceivedPhone: String? {
        get { requestOTPPhoneReceivedPhoneLock.withLock { requestOTPPhoneUnderlyingReceivedPhone } }
        set { requestOTPPhoneReceivedPhoneLock.withLock { requestOTPPhoneUnderlyingReceivedPhone = newValue } }
    }
    private let requestOTPPhoneReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var requestOTPPhoneUnderlyingReceivedInvocations: [String] = []
    var requestOTPPhoneReceivedInvocations: [String] {
        get { requestOTPPhoneReceivedInvocationsLock.withLock { requestOTPPhoneUnderlyingReceivedInvocations } }
        set { requestOTPPhoneReceivedInvocationsLock.withLock { requestOTPPhoneUnderlyingReceivedInvocations = newValue } }
    }

    private let requestOTPPhoneReturnValueLock = NSLock()
    private nonisolated(unsafe) var requestOTPPhoneUnderlyingReturnValue: Result<SelectOTPChallenge, SelectAPIError>!
    var requestOTPPhoneReturnValue: Result<SelectOTPChallenge, SelectAPIError>! {
        get { requestOTPPhoneReturnValueLock.withLock { requestOTPPhoneUnderlyingReturnValue } }
        set { requestOTPPhoneReturnValueLock.withLock { requestOTPPhoneUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var requestOTPPhoneClosure: ((String) async -> Result<SelectOTPChallenge, SelectAPIError>)?

    @concurrent func requestOTP(phone: String) async -> Result<SelectOTPChallenge, SelectAPIError> {
        requestOTPPhoneCallsCountLock.withLock { requestOTPPhoneUnderlyingCallsCount += 1 }
        requestOTPPhoneReceivedPhone = phone
        requestOTPPhoneReceivedInvocationsLock.withLock { requestOTPPhoneUnderlyingReceivedInvocations.append(phone) }
        if let requestOTPPhoneClosure = requestOTPPhoneClosure {
            return await requestOTPPhoneClosure(phone)
        } else {
            return requestOTPPhoneReturnValue
        }
    }
    //MARK: - otpStatus

    private let otpStatusRequestIDCallsCountLock = NSLock()
    private nonisolated(unsafe) var otpStatusRequestIDUnderlyingCallsCount = 0
    var otpStatusRequestIDCallsCount: Int {
        get { otpStatusRequestIDCallsCountLock.withLock { otpStatusRequestIDUnderlyingCallsCount } }
        set { otpStatusRequestIDCallsCountLock.withLock { otpStatusRequestIDUnderlyingCallsCount = newValue } }
    }
    var otpStatusRequestIDCalled: Bool {
        return otpStatusRequestIDCallsCount > 0
    }
    private let otpStatusRequestIDReceivedRequestIDLock = NSLock()
    private nonisolated(unsafe) var otpStatusRequestIDUnderlyingReceivedRequestID: String?
    var otpStatusRequestIDReceivedRequestID: String? {
        get { otpStatusRequestIDReceivedRequestIDLock.withLock { otpStatusRequestIDUnderlyingReceivedRequestID } }
        set { otpStatusRequestIDReceivedRequestIDLock.withLock { otpStatusRequestIDUnderlyingReceivedRequestID = newValue } }
    }
    private let otpStatusRequestIDReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var otpStatusRequestIDUnderlyingReceivedInvocations: [String] = []
    var otpStatusRequestIDReceivedInvocations: [String] {
        get { otpStatusRequestIDReceivedInvocationsLock.withLock { otpStatusRequestIDUnderlyingReceivedInvocations } }
        set { otpStatusRequestIDReceivedInvocationsLock.withLock { otpStatusRequestIDUnderlyingReceivedInvocations = newValue } }
    }

    private let otpStatusRequestIDReturnValueLock = NSLock()
    private nonisolated(unsafe) var otpStatusRequestIDUnderlyingReturnValue: Result<SelectOTPStatus, SelectAPIError>!
    var otpStatusRequestIDReturnValue: Result<SelectOTPStatus, SelectAPIError>! {
        get { otpStatusRequestIDReturnValueLock.withLock { otpStatusRequestIDUnderlyingReturnValue } }
        set { otpStatusRequestIDReturnValueLock.withLock { otpStatusRequestIDUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var otpStatusRequestIDClosure: ((String) async -> Result<SelectOTPStatus, SelectAPIError>)?

    @concurrent func otpStatus(requestID: String) async -> Result<SelectOTPStatus, SelectAPIError> {
        otpStatusRequestIDCallsCountLock.withLock { otpStatusRequestIDUnderlyingCallsCount += 1 }
        otpStatusRequestIDReceivedRequestID = requestID
        otpStatusRequestIDReceivedInvocationsLock.withLock { otpStatusRequestIDUnderlyingReceivedInvocations.append(requestID) }
        if let otpStatusRequestIDClosure = otpStatusRequestIDClosure {
            return await otpStatusRequestIDClosure(requestID)
        } else {
            return otpStatusRequestIDReturnValue
        }
    }
    //MARK: - verifyOTP

    private let verifyOTPRequestIDCodeCallsCountLock = NSLock()
    private nonisolated(unsafe) var verifyOTPRequestIDCodeUnderlyingCallsCount = 0
    var verifyOTPRequestIDCodeCallsCount: Int {
        get { verifyOTPRequestIDCodeCallsCountLock.withLock { verifyOTPRequestIDCodeUnderlyingCallsCount } }
        set { verifyOTPRequestIDCodeCallsCountLock.withLock { verifyOTPRequestIDCodeUnderlyingCallsCount = newValue } }
    }
    var verifyOTPRequestIDCodeCalled: Bool {
        return verifyOTPRequestIDCodeCallsCount > 0
    }
    private let verifyOTPRequestIDCodeReceivedArgumentsLock = NSLock()
    private nonisolated(unsafe) var verifyOTPRequestIDCodeUnderlyingReceivedArguments: (requestID: String, code: String)?
    var verifyOTPRequestIDCodeReceivedArguments: (requestID: String, code: String)? {
        get { verifyOTPRequestIDCodeReceivedArgumentsLock.withLock { verifyOTPRequestIDCodeUnderlyingReceivedArguments } }
        set { verifyOTPRequestIDCodeReceivedArgumentsLock.withLock { verifyOTPRequestIDCodeUnderlyingReceivedArguments = newValue } }
    }
    private let verifyOTPRequestIDCodeReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var verifyOTPRequestIDCodeUnderlyingReceivedInvocations: [(requestID: String, code: String)] = []
    var verifyOTPRequestIDCodeReceivedInvocations: [(requestID: String, code: String)] {
        get { verifyOTPRequestIDCodeReceivedInvocationsLock.withLock { verifyOTPRequestIDCodeUnderlyingReceivedInvocations } }
        set { verifyOTPRequestIDCodeReceivedInvocationsLock.withLock { verifyOTPRequestIDCodeUnderlyingReceivedInvocations = newValue } }
    }

    private let verifyOTPRequestIDCodeReturnValueLock = NSLock()
    private nonisolated(unsafe) var verifyOTPRequestIDCodeUnderlyingReturnValue: Result<SelectOTPVerification, SelectAPIError>!
    var verifyOTPRequestIDCodeReturnValue: Result<SelectOTPVerification, SelectAPIError>! {
        get { verifyOTPRequestIDCodeReturnValueLock.withLock { verifyOTPRequestIDCodeUnderlyingReturnValue } }
        set { verifyOTPRequestIDCodeReturnValueLock.withLock { verifyOTPRequestIDCodeUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var verifyOTPRequestIDCodeClosure: ((String, String) async -> Result<SelectOTPVerification, SelectAPIError>)?

    @concurrent func verifyOTP(requestID: String, code: String) async -> Result<SelectOTPVerification, SelectAPIError> {
        verifyOTPRequestIDCodeCallsCountLock.withLock { verifyOTPRequestIDCodeUnderlyingCallsCount += 1 }
        verifyOTPRequestIDCodeReceivedArguments = (requestID: requestID, code: code)
        verifyOTPRequestIDCodeReceivedInvocationsLock.withLock { verifyOTPRequestIDCodeUnderlyingReceivedInvocations.append((requestID: requestID, code: code)) }
        if let verifyOTPRequestIDCodeClosure = verifyOTPRequestIDCodeClosure {
            return await verifyOTPRequestIDCodeClosure(requestID, code)
        } else {
            return verifyOTPRequestIDCodeReturnValue
        }
    }
    //MARK: - completeRegistration

    private let completeRegistrationCallsCountLock = NSLock()
    private nonisolated(unsafe) var completeRegistrationUnderlyingCallsCount = 0
    var completeRegistrationCallsCount: Int {
        get { completeRegistrationCallsCountLock.withLock { completeRegistrationUnderlyingCallsCount } }
        set { completeRegistrationCallsCountLock.withLock { completeRegistrationUnderlyingCallsCount = newValue } }
    }
    var completeRegistrationCalled: Bool {
        return completeRegistrationCallsCount > 0
    }
    private let completeRegistrationReceivedRequestLock = NSLock()
    private nonisolated(unsafe) var completeRegistrationUnderlyingReceivedRequest: SelectRegistrationRequest?
    var completeRegistrationReceivedRequest: SelectRegistrationRequest? {
        get { completeRegistrationReceivedRequestLock.withLock { completeRegistrationUnderlyingReceivedRequest } }
        set { completeRegistrationReceivedRequestLock.withLock { completeRegistrationUnderlyingReceivedRequest = newValue } }
    }
    private let completeRegistrationReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var completeRegistrationUnderlyingReceivedInvocations: [SelectRegistrationRequest] = []
    var completeRegistrationReceivedInvocations: [SelectRegistrationRequest] {
        get { completeRegistrationReceivedInvocationsLock.withLock { completeRegistrationUnderlyingReceivedInvocations } }
        set { completeRegistrationReceivedInvocationsLock.withLock { completeRegistrationUnderlyingReceivedInvocations = newValue } }
    }

    private let completeRegistrationReturnValueLock = NSLock()
    private nonisolated(unsafe) var completeRegistrationUnderlyingReturnValue: Result<SelectLoginToken, SelectAPIError>!
    var completeRegistrationReturnValue: Result<SelectLoginToken, SelectAPIError>! {
        get { completeRegistrationReturnValueLock.withLock { completeRegistrationUnderlyingReturnValue } }
        set { completeRegistrationReturnValueLock.withLock { completeRegistrationUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var completeRegistrationClosure: ((SelectRegistrationRequest) async -> Result<SelectLoginToken, SelectAPIError>)?

    @concurrent func completeRegistration(_ request: SelectRegistrationRequest) async -> Result<SelectLoginToken, SelectAPIError> {
        completeRegistrationCallsCountLock.withLock { completeRegistrationUnderlyingCallsCount += 1 }
        completeRegistrationReceivedRequest = request
        completeRegistrationReceivedInvocationsLock.withLock { completeRegistrationUnderlyingReceivedInvocations.append(request) }
        if let completeRegistrationClosure = completeRegistrationClosure {
            return await completeRegistrationClosure(request)
        } else {
            return completeRegistrationReturnValue
        }
    }
    //MARK: - requestReauth

    private let requestReauthCallsCountLock = NSLock()
    private nonisolated(unsafe) var requestReauthUnderlyingCallsCount = 0
    var requestReauthCallsCount: Int {
        get { requestReauthCallsCountLock.withLock { requestReauthUnderlyingCallsCount } }
        set { requestReauthCallsCountLock.withLock { requestReauthUnderlyingCallsCount = newValue } }
    }
    var requestReauthCalled: Bool {
        return requestReauthCallsCount > 0
    }

    private let requestReauthReturnValueLock = NSLock()
    private nonisolated(unsafe) var requestReauthUnderlyingReturnValue: Result<SelectOTPChallenge, SelectAPIError>!
    var requestReauthReturnValue: Result<SelectOTPChallenge, SelectAPIError>! {
        get { requestReauthReturnValueLock.withLock { requestReauthUnderlyingReturnValue } }
        set { requestReauthReturnValueLock.withLock { requestReauthUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var requestReauthClosure: (() async -> Result<SelectOTPChallenge, SelectAPIError>)?

    @concurrent func requestReauth() async -> Result<SelectOTPChallenge, SelectAPIError> {
        requestReauthCallsCountLock.withLock { requestReauthUnderlyingCallsCount += 1 }
        if let requestReauthClosure = requestReauthClosure {
            return await requestReauthClosure()
        } else {
            return requestReauthReturnValue
        }
    }
    //MARK: - verifyReauth

    private let verifyReauthRequestIDCodeCallsCountLock = NSLock()
    private nonisolated(unsafe) var verifyReauthRequestIDCodeUnderlyingCallsCount = 0
    var verifyReauthRequestIDCodeCallsCount: Int {
        get { verifyReauthRequestIDCodeCallsCountLock.withLock { verifyReauthRequestIDCodeUnderlyingCallsCount } }
        set { verifyReauthRequestIDCodeCallsCountLock.withLock { verifyReauthRequestIDCodeUnderlyingCallsCount = newValue } }
    }
    var verifyReauthRequestIDCodeCalled: Bool {
        return verifyReauthRequestIDCodeCallsCount > 0
    }
    private let verifyReauthRequestIDCodeReceivedArgumentsLock = NSLock()
    private nonisolated(unsafe) var verifyReauthRequestIDCodeUnderlyingReceivedArguments: (requestID: String, code: String)?
    var verifyReauthRequestIDCodeReceivedArguments: (requestID: String, code: String)? {
        get { verifyReauthRequestIDCodeReceivedArgumentsLock.withLock { verifyReauthRequestIDCodeUnderlyingReceivedArguments } }
        set { verifyReauthRequestIDCodeReceivedArgumentsLock.withLock { verifyReauthRequestIDCodeUnderlyingReceivedArguments = newValue } }
    }
    private let verifyReauthRequestIDCodeReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var verifyReauthRequestIDCodeUnderlyingReceivedInvocations: [(requestID: String, code: String)] = []
    var verifyReauthRequestIDCodeReceivedInvocations: [(requestID: String, code: String)] {
        get { verifyReauthRequestIDCodeReceivedInvocationsLock.withLock { verifyReauthRequestIDCodeUnderlyingReceivedInvocations } }
        set { verifyReauthRequestIDCodeReceivedInvocationsLock.withLock { verifyReauthRequestIDCodeUnderlyingReceivedInvocations = newValue } }
    }

    private let verifyReauthRequestIDCodeReturnValueLock = NSLock()
    private nonisolated(unsafe) var verifyReauthRequestIDCodeUnderlyingReturnValue: Result<SelectReauthCode, SelectAPIError>!
    var verifyReauthRequestIDCodeReturnValue: Result<SelectReauthCode, SelectAPIError>! {
        get { verifyReauthRequestIDCodeReturnValueLock.withLock { verifyReauthRequestIDCodeUnderlyingReturnValue } }
        set { verifyReauthRequestIDCodeReturnValueLock.withLock { verifyReauthRequestIDCodeUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var verifyReauthRequestIDCodeClosure: ((String, String) async -> Result<SelectReauthCode, SelectAPIError>)?

    @concurrent func verifyReauth(requestID: String, code: String) async -> Result<SelectReauthCode, SelectAPIError> {
        verifyReauthRequestIDCodeCallsCountLock.withLock { verifyReauthRequestIDCodeUnderlyingCallsCount += 1 }
        verifyReauthRequestIDCodeReceivedArguments = (requestID: requestID, code: code)
        verifyReauthRequestIDCodeReceivedInvocationsLock.withLock { verifyReauthRequestIDCodeUnderlyingReceivedInvocations.append((requestID: requestID, code: code)) }
        if let verifyReauthRequestIDCodeClosure = verifyReauthRequestIDCodeClosure {
            return await verifyReauthRequestIDCodeClosure(requestID, code)
        } else {
            return verifyReauthRequestIDCodeReturnValue
        }
    }
    //MARK: - profile

    private let profileUserIDCallsCountLock = NSLock()
    private nonisolated(unsafe) var profileUserIDUnderlyingCallsCount = 0
    var profileUserIDCallsCount: Int {
        get { profileUserIDCallsCountLock.withLock { profileUserIDUnderlyingCallsCount } }
        set { profileUserIDCallsCountLock.withLock { profileUserIDUnderlyingCallsCount = newValue } }
    }
    var profileUserIDCalled: Bool {
        return profileUserIDCallsCount > 0
    }
    private let profileUserIDReceivedUserIDLock = NSLock()
    private nonisolated(unsafe) var profileUserIDUnderlyingReceivedUserID: String?
    var profileUserIDReceivedUserID: String? {
        get { profileUserIDReceivedUserIDLock.withLock { profileUserIDUnderlyingReceivedUserID } }
        set { profileUserIDReceivedUserIDLock.withLock { profileUserIDUnderlyingReceivedUserID = newValue } }
    }
    private let profileUserIDReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var profileUserIDUnderlyingReceivedInvocations: [String] = []
    var profileUserIDReceivedInvocations: [String] {
        get { profileUserIDReceivedInvocationsLock.withLock { profileUserIDUnderlyingReceivedInvocations } }
        set { profileUserIDReceivedInvocationsLock.withLock { profileUserIDUnderlyingReceivedInvocations = newValue } }
    }

    private let profileUserIDReturnValueLock = NSLock()
    private nonisolated(unsafe) var profileUserIDUnderlyingReturnValue: Result<SelectProfile, SelectAPIError>!
    var profileUserIDReturnValue: Result<SelectProfile, SelectAPIError>! {
        get { profileUserIDReturnValueLock.withLock { profileUserIDUnderlyingReturnValue } }
        set { profileUserIDReturnValueLock.withLock { profileUserIDUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var profileUserIDClosure: ((String) async -> Result<SelectProfile, SelectAPIError>)?

    @concurrent func profile(userID: String) async -> Result<SelectProfile, SelectAPIError> {
        profileUserIDCallsCountLock.withLock { profileUserIDUnderlyingCallsCount += 1 }
        profileUserIDReceivedUserID = userID
        profileUserIDReceivedInvocationsLock.withLock { profileUserIDUnderlyingReceivedInvocations.append(userID) }
        if let profileUserIDClosure = profileUserIDClosure {
            return await profileUserIDClosure(userID)
        } else {
            return profileUserIDReturnValue
        }
    }
    //MARK: - updateMyProfile

    private let updateMyProfileCallsCountLock = NSLock()
    private nonisolated(unsafe) var updateMyProfileUnderlyingCallsCount = 0
    var updateMyProfileCallsCount: Int {
        get { updateMyProfileCallsCountLock.withLock { updateMyProfileUnderlyingCallsCount } }
        set { updateMyProfileCallsCountLock.withLock { updateMyProfileUnderlyingCallsCount = newValue } }
    }
    var updateMyProfileCalled: Bool {
        return updateMyProfileCallsCount > 0
    }
    private let updateMyProfileReceivedUpdateLock = NSLock()
    private nonisolated(unsafe) var updateMyProfileUnderlyingReceivedUpdate: SelectProfileUpdate?
    var updateMyProfileReceivedUpdate: SelectProfileUpdate? {
        get { updateMyProfileReceivedUpdateLock.withLock { updateMyProfileUnderlyingReceivedUpdate } }
        set { updateMyProfileReceivedUpdateLock.withLock { updateMyProfileUnderlyingReceivedUpdate = newValue } }
    }
    private let updateMyProfileReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var updateMyProfileUnderlyingReceivedInvocations: [SelectProfileUpdate] = []
    var updateMyProfileReceivedInvocations: [SelectProfileUpdate] {
        get { updateMyProfileReceivedInvocationsLock.withLock { updateMyProfileUnderlyingReceivedInvocations } }
        set { updateMyProfileReceivedInvocationsLock.withLock { updateMyProfileUnderlyingReceivedInvocations = newValue } }
    }

    private let updateMyProfileReturnValueLock = NSLock()
    private nonisolated(unsafe) var updateMyProfileUnderlyingReturnValue: Result<SelectProfile, SelectAPIError>!
    var updateMyProfileReturnValue: Result<SelectProfile, SelectAPIError>! {
        get { updateMyProfileReturnValueLock.withLock { updateMyProfileUnderlyingReturnValue } }
        set { updateMyProfileReturnValueLock.withLock { updateMyProfileUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var updateMyProfileClosure: ((SelectProfileUpdate) async -> Result<SelectProfile, SelectAPIError>)?

    @concurrent func updateMyProfile(_ update: SelectProfileUpdate) async -> Result<SelectProfile, SelectAPIError> {
        updateMyProfileCallsCountLock.withLock { updateMyProfileUnderlyingCallsCount += 1 }
        updateMyProfileReceivedUpdate = update
        updateMyProfileReceivedInvocationsLock.withLock { updateMyProfileUnderlyingReceivedInvocations.append(update) }
        if let updateMyProfileClosure = updateMyProfileClosure {
            return await updateMyProfileClosure(update)
        } else {
            return updateMyProfileReturnValue
        }
    }
    //MARK: - deleteMe

    private let deleteMeReauthCodeCallsCountLock = NSLock()
    private nonisolated(unsafe) var deleteMeReauthCodeUnderlyingCallsCount = 0
    var deleteMeReauthCodeCallsCount: Int {
        get { deleteMeReauthCodeCallsCountLock.withLock { deleteMeReauthCodeUnderlyingCallsCount } }
        set { deleteMeReauthCodeCallsCountLock.withLock { deleteMeReauthCodeUnderlyingCallsCount = newValue } }
    }
    var deleteMeReauthCodeCalled: Bool {
        return deleteMeReauthCodeCallsCount > 0
    }
    private let deleteMeReauthCodeReceivedReauthCodeLock = NSLock()
    private nonisolated(unsafe) var deleteMeReauthCodeUnderlyingReceivedReauthCode: String?
    var deleteMeReauthCodeReceivedReauthCode: String? {
        get { deleteMeReauthCodeReceivedReauthCodeLock.withLock { deleteMeReauthCodeUnderlyingReceivedReauthCode } }
        set { deleteMeReauthCodeReceivedReauthCodeLock.withLock { deleteMeReauthCodeUnderlyingReceivedReauthCode = newValue } }
    }
    private let deleteMeReauthCodeReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var deleteMeReauthCodeUnderlyingReceivedInvocations: [String] = []
    var deleteMeReauthCodeReceivedInvocations: [String] {
        get { deleteMeReauthCodeReceivedInvocationsLock.withLock { deleteMeReauthCodeUnderlyingReceivedInvocations } }
        set { deleteMeReauthCodeReceivedInvocationsLock.withLock { deleteMeReauthCodeUnderlyingReceivedInvocations = newValue } }
    }

    private let deleteMeReauthCodeReturnValueLock = NSLock()
    private nonisolated(unsafe) var deleteMeReauthCodeUnderlyingReturnValue: Result<Void, SelectAPIError>!
    var deleteMeReauthCodeReturnValue: Result<Void, SelectAPIError>! {
        get { deleteMeReauthCodeReturnValueLock.withLock { deleteMeReauthCodeUnderlyingReturnValue } }
        set { deleteMeReauthCodeReturnValueLock.withLock { deleteMeReauthCodeUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var deleteMeReauthCodeClosure: ((String) async -> Result<Void, SelectAPIError>)?

    @concurrent func deleteMe(reauthCode: String) async -> Result<Void, SelectAPIError> {
        deleteMeReauthCodeCallsCountLock.withLock { deleteMeReauthCodeUnderlyingCallsCount += 1 }
        deleteMeReauthCodeReceivedReauthCode = reauthCode
        deleteMeReauthCodeReceivedInvocationsLock.withLock { deleteMeReauthCodeUnderlyingReceivedInvocations.append(reauthCode) }
        if let deleteMeReauthCodeClosure = deleteMeReauthCodeClosure {
            return await deleteMeReauthCodeClosure(reauthCode)
        } else {
            return deleteMeReauthCodeReturnValue
        }
    }
    //MARK: - dmPolicy

    private let dmPolicyCallsCountLock = NSLock()
    private nonisolated(unsafe) var dmPolicyUnderlyingCallsCount = 0
    var dmPolicyCallsCount: Int {
        get { dmPolicyCallsCountLock.withLock { dmPolicyUnderlyingCallsCount } }
        set { dmPolicyCallsCountLock.withLock { dmPolicyUnderlyingCallsCount = newValue } }
    }
    var dmPolicyCalled: Bool {
        return dmPolicyCallsCount > 0
    }

    private let dmPolicyReturnValueLock = NSLock()
    private nonisolated(unsafe) var dmPolicyUnderlyingReturnValue: Result<SelectDMPolicy, SelectAPIError>!
    var dmPolicyReturnValue: Result<SelectDMPolicy, SelectAPIError>! {
        get { dmPolicyReturnValueLock.withLock { dmPolicyUnderlyingReturnValue } }
        set { dmPolicyReturnValueLock.withLock { dmPolicyUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var dmPolicyClosure: (() async -> Result<SelectDMPolicy, SelectAPIError>)?

    @concurrent func dmPolicy() async -> Result<SelectDMPolicy, SelectAPIError> {
        dmPolicyCallsCountLock.withLock { dmPolicyUnderlyingCallsCount += 1 }
        if let dmPolicyClosure = dmPolicyClosure {
            return await dmPolicyClosure()
        } else {
            return dmPolicyReturnValue
        }
    }
    //MARK: - setDMPolicy

    private let setDMPolicyCallsCountLock = NSLock()
    private nonisolated(unsafe) var setDMPolicyUnderlyingCallsCount = 0
    var setDMPolicyCallsCount: Int {
        get { setDMPolicyCallsCountLock.withLock { setDMPolicyUnderlyingCallsCount } }
        set { setDMPolicyCallsCountLock.withLock { setDMPolicyUnderlyingCallsCount = newValue } }
    }
    var setDMPolicyCalled: Bool {
        return setDMPolicyCallsCount > 0
    }
    private let setDMPolicyReceivedPolicyLock = NSLock()
    private nonisolated(unsafe) var setDMPolicyUnderlyingReceivedPolicy: SelectDMPolicy?
    var setDMPolicyReceivedPolicy: SelectDMPolicy? {
        get { setDMPolicyReceivedPolicyLock.withLock { setDMPolicyUnderlyingReceivedPolicy } }
        set { setDMPolicyReceivedPolicyLock.withLock { setDMPolicyUnderlyingReceivedPolicy = newValue } }
    }
    private let setDMPolicyReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var setDMPolicyUnderlyingReceivedInvocations: [SelectDMPolicy] = []
    var setDMPolicyReceivedInvocations: [SelectDMPolicy] {
        get { setDMPolicyReceivedInvocationsLock.withLock { setDMPolicyUnderlyingReceivedInvocations } }
        set { setDMPolicyReceivedInvocationsLock.withLock { setDMPolicyUnderlyingReceivedInvocations = newValue } }
    }

    private let setDMPolicyReturnValueLock = NSLock()
    private nonisolated(unsafe) var setDMPolicyUnderlyingReturnValue: Result<SelectDMPolicy, SelectAPIError>!
    var setDMPolicyReturnValue: Result<SelectDMPolicy, SelectAPIError>! {
        get { setDMPolicyReturnValueLock.withLock { setDMPolicyUnderlyingReturnValue } }
        set { setDMPolicyReturnValueLock.withLock { setDMPolicyUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var setDMPolicyClosure: ((SelectDMPolicy) async -> Result<SelectDMPolicy, SelectAPIError>)?

    @concurrent func setDMPolicy(_ policy: SelectDMPolicy) async -> Result<SelectDMPolicy, SelectAPIError> {
        setDMPolicyCallsCountLock.withLock { setDMPolicyUnderlyingCallsCount += 1 }
        setDMPolicyReceivedPolicy = policy
        setDMPolicyReceivedInvocationsLock.withLock { setDMPolicyUnderlyingReceivedInvocations.append(policy) }
        if let setDMPolicyClosure = setDMPolicyClosure {
            return await setDMPolicyClosure(policy)
        } else {
            return setDMPolicyReturnValue
        }
    }
    //MARK: - roles

    private let rolesUserIDsCallsCountLock = NSLock()
    private nonisolated(unsafe) var rolesUserIDsUnderlyingCallsCount = 0
    var rolesUserIDsCallsCount: Int {
        get { rolesUserIDsCallsCountLock.withLock { rolesUserIDsUnderlyingCallsCount } }
        set { rolesUserIDsCallsCountLock.withLock { rolesUserIDsUnderlyingCallsCount = newValue } }
    }
    var rolesUserIDsCalled: Bool {
        return rolesUserIDsCallsCount > 0
    }
    private let rolesUserIDsReceivedUserIDsLock = NSLock()
    private nonisolated(unsafe) var rolesUserIDsUnderlyingReceivedUserIDs: [String]?
    var rolesUserIDsReceivedUserIDs: [String]? {
        get { rolesUserIDsReceivedUserIDsLock.withLock { rolesUserIDsUnderlyingReceivedUserIDs } }
        set { rolesUserIDsReceivedUserIDsLock.withLock { rolesUserIDsUnderlyingReceivedUserIDs = newValue } }
    }
    private let rolesUserIDsReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var rolesUserIDsUnderlyingReceivedInvocations: [[String]] = []
    var rolesUserIDsReceivedInvocations: [[String]] {
        get { rolesUserIDsReceivedInvocationsLock.withLock { rolesUserIDsUnderlyingReceivedInvocations } }
        set { rolesUserIDsReceivedInvocationsLock.withLock { rolesUserIDsUnderlyingReceivedInvocations = newValue } }
    }

    private let rolesUserIDsReturnValueLock = NSLock()
    private nonisolated(unsafe) var rolesUserIDsUnderlyingReturnValue: Result<[SelectUserRole], SelectAPIError>!
    var rolesUserIDsReturnValue: Result<[SelectUserRole], SelectAPIError>! {
        get { rolesUserIDsReturnValueLock.withLock { rolesUserIDsUnderlyingReturnValue } }
        set { rolesUserIDsReturnValueLock.withLock { rolesUserIDsUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var rolesUserIDsClosure: (([String]) async -> Result<[SelectUserRole], SelectAPIError>)?

    @concurrent func roles(userIDs: [String]) async -> Result<[SelectUserRole], SelectAPIError> {
        rolesUserIDsCallsCountLock.withLock { rolesUserIDsUnderlyingCallsCount += 1 }
        rolesUserIDsReceivedUserIDs = userIDs
        rolesUserIDsReceivedInvocationsLock.withLock { rolesUserIDsUnderlyingReceivedInvocations.append(userIDs) }
        if let rolesUserIDsClosure = rolesUserIDsClosure {
            return await rolesUserIDsClosure(userIDs)
        } else {
            return rolesUserIDsReturnValue
        }
    }
    //MARK: - cities

    private let citiesCallsCountLock = NSLock()
    private nonisolated(unsafe) var citiesUnderlyingCallsCount = 0
    var citiesCallsCount: Int {
        get { citiesCallsCountLock.withLock { citiesUnderlyingCallsCount } }
        set { citiesCallsCountLock.withLock { citiesUnderlyingCallsCount = newValue } }
    }
    var citiesCalled: Bool {
        return citiesCallsCount > 0
    }

    private let citiesReturnValueLock = NSLock()
    private nonisolated(unsafe) var citiesUnderlyingReturnValue: Result<[SelectCity], SelectAPIError>!
    var citiesReturnValue: Result<[SelectCity], SelectAPIError>! {
        get { citiesReturnValueLock.withLock { citiesUnderlyingReturnValue } }
        set { citiesReturnValueLock.withLock { citiesUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var citiesClosure: (() async -> Result<[SelectCity], SelectAPIError>)?

    @concurrent func cities() async -> Result<[SelectCity], SelectAPIError> {
        citiesCallsCountLock.withLock { citiesUnderlyingCallsCount += 1 }
        if let citiesClosure = citiesClosure {
            return await citiesClosure()
        } else {
            return citiesReturnValue
        }
    }
    //MARK: - myCities

    private let myCitiesCallsCountLock = NSLock()
    private nonisolated(unsafe) var myCitiesUnderlyingCallsCount = 0
    var myCitiesCallsCount: Int {
        get { myCitiesCallsCountLock.withLock { myCitiesUnderlyingCallsCount } }
        set { myCitiesCallsCountLock.withLock { myCitiesUnderlyingCallsCount = newValue } }
    }
    var myCitiesCalled: Bool {
        return myCitiesCallsCount > 0
    }

    private let myCitiesReturnValueLock = NSLock()
    private nonisolated(unsafe) var myCitiesUnderlyingReturnValue: Result<[String], SelectAPIError>!
    var myCitiesReturnValue: Result<[String], SelectAPIError>! {
        get { myCitiesReturnValueLock.withLock { myCitiesUnderlyingReturnValue } }
        set { myCitiesReturnValueLock.withLock { myCitiesUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var myCitiesClosure: (() async -> Result<[String], SelectAPIError>)?

    @concurrent func myCities() async -> Result<[String], SelectAPIError> {
        myCitiesCallsCountLock.withLock { myCitiesUnderlyingCallsCount += 1 }
        if let myCitiesClosure = myCitiesClosure {
            return await myCitiesClosure()
        } else {
            return myCitiesReturnValue
        }
    }
    //MARK: - setMyCities

    private let setMyCitiesCallsCountLock = NSLock()
    private nonisolated(unsafe) var setMyCitiesUnderlyingCallsCount = 0
    var setMyCitiesCallsCount: Int {
        get { setMyCitiesCallsCountLock.withLock { setMyCitiesUnderlyingCallsCount } }
        set { setMyCitiesCallsCountLock.withLock { setMyCitiesUnderlyingCallsCount = newValue } }
    }
    var setMyCitiesCalled: Bool {
        return setMyCitiesCallsCount > 0
    }
    private let setMyCitiesReceivedCityIDsLock = NSLock()
    private nonisolated(unsafe) var setMyCitiesUnderlyingReceivedCityIDs: [String]?
    var setMyCitiesReceivedCityIDs: [String]? {
        get { setMyCitiesReceivedCityIDsLock.withLock { setMyCitiesUnderlyingReceivedCityIDs } }
        set { setMyCitiesReceivedCityIDsLock.withLock { setMyCitiesUnderlyingReceivedCityIDs = newValue } }
    }
    private let setMyCitiesReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var setMyCitiesUnderlyingReceivedInvocations: [[String]] = []
    var setMyCitiesReceivedInvocations: [[String]] {
        get { setMyCitiesReceivedInvocationsLock.withLock { setMyCitiesUnderlyingReceivedInvocations } }
        set { setMyCitiesReceivedInvocationsLock.withLock { setMyCitiesUnderlyingReceivedInvocations = newValue } }
    }

    private let setMyCitiesReturnValueLock = NSLock()
    private nonisolated(unsafe) var setMyCitiesUnderlyingReturnValue: Result<[String], SelectAPIError>!
    var setMyCitiesReturnValue: Result<[String], SelectAPIError>! {
        get { setMyCitiesReturnValueLock.withLock { setMyCitiesUnderlyingReturnValue } }
        set { setMyCitiesReturnValueLock.withLock { setMyCitiesUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var setMyCitiesClosure: (([String]) async -> Result<[String], SelectAPIError>)?

    @concurrent func setMyCities(_ cityIDs: [String]) async -> Result<[String], SelectAPIError> {
        setMyCitiesCallsCountLock.withLock { setMyCitiesUnderlyingCallsCount += 1 }
        setMyCitiesReceivedCityIDs = cityIDs
        setMyCitiesReceivedInvocationsLock.withLock { setMyCitiesUnderlyingReceivedInvocations.append(cityIDs) }
        if let setMyCitiesClosure = setMyCitiesClosure {
            return await setMyCitiesClosure(cityIDs)
        } else {
            return setMyCitiesReturnValue
        }
    }
    //MARK: - groups

    private let groupsCityIDQueryCursorLimitCallsCountLock = NSLock()
    private nonisolated(unsafe) var groupsCityIDQueryCursorLimitUnderlyingCallsCount = 0
    var groupsCityIDQueryCursorLimitCallsCount: Int {
        get { groupsCityIDQueryCursorLimitCallsCountLock.withLock { groupsCityIDQueryCursorLimitUnderlyingCallsCount } }
        set { groupsCityIDQueryCursorLimitCallsCountLock.withLock { groupsCityIDQueryCursorLimitUnderlyingCallsCount = newValue } }
    }
    var groupsCityIDQueryCursorLimitCalled: Bool {
        return groupsCityIDQueryCursorLimitCallsCount > 0
    }
    private let groupsCityIDQueryCursorLimitReceivedArgumentsLock = NSLock()
    private nonisolated(unsafe) var groupsCityIDQueryCursorLimitUnderlyingReceivedArguments: (cityID: String?, query: String?, cursor: String?, limit: Int?)?
    var groupsCityIDQueryCursorLimitReceivedArguments: (cityID: String?, query: String?, cursor: String?, limit: Int?)? {
        get { groupsCityIDQueryCursorLimitReceivedArgumentsLock.withLock { groupsCityIDQueryCursorLimitUnderlyingReceivedArguments } }
        set { groupsCityIDQueryCursorLimitReceivedArgumentsLock.withLock { groupsCityIDQueryCursorLimitUnderlyingReceivedArguments = newValue } }
    }
    private let groupsCityIDQueryCursorLimitReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var groupsCityIDQueryCursorLimitUnderlyingReceivedInvocations: [(cityID: String?, query: String?, cursor: String?, limit: Int?)] = []
    var groupsCityIDQueryCursorLimitReceivedInvocations: [(cityID: String?, query: String?, cursor: String?, limit: Int?)] {
        get { groupsCityIDQueryCursorLimitReceivedInvocationsLock.withLock { groupsCityIDQueryCursorLimitUnderlyingReceivedInvocations } }
        set { groupsCityIDQueryCursorLimitReceivedInvocationsLock.withLock { groupsCityIDQueryCursorLimitUnderlyingReceivedInvocations = newValue } }
    }

    private let groupsCityIDQueryCursorLimitReturnValueLock = NSLock()
    private nonisolated(unsafe) var groupsCityIDQueryCursorLimitUnderlyingReturnValue: Result<SelectGroupPage, SelectAPIError>!
    var groupsCityIDQueryCursorLimitReturnValue: Result<SelectGroupPage, SelectAPIError>! {
        get { groupsCityIDQueryCursorLimitReturnValueLock.withLock { groupsCityIDQueryCursorLimitUnderlyingReturnValue } }
        set { groupsCityIDQueryCursorLimitReturnValueLock.withLock { groupsCityIDQueryCursorLimitUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var groupsCityIDQueryCursorLimitClosure: ((String?, String?, String?, Int?) async -> Result<SelectGroupPage, SelectAPIError>)?

    @concurrent func groups(cityID: String?, query: String?, cursor: String?, limit: Int?) async -> Result<SelectGroupPage, SelectAPIError> {
        groupsCityIDQueryCursorLimitCallsCountLock.withLock { groupsCityIDQueryCursorLimitUnderlyingCallsCount += 1 }
        groupsCityIDQueryCursorLimitReceivedArguments = (cityID: cityID, query: query, cursor: cursor, limit: limit)
        groupsCityIDQueryCursorLimitReceivedInvocationsLock.withLock { groupsCityIDQueryCursorLimitUnderlyingReceivedInvocations.append((cityID: cityID, query: query, cursor: cursor, limit: limit)) }
        if let groupsCityIDQueryCursorLimitClosure = groupsCityIDQueryCursorLimitClosure {
            return await groupsCityIDQueryCursorLimitClosure(cityID, query, cursor, limit)
        } else {
            return groupsCityIDQueryCursorLimitReturnValue
        }
    }
    //MARK: - createGroup

    private let createGroupCallsCountLock = NSLock()
    private nonisolated(unsafe) var createGroupUnderlyingCallsCount = 0
    var createGroupCallsCount: Int {
        get { createGroupCallsCountLock.withLock { createGroupUnderlyingCallsCount } }
        set { createGroupCallsCountLock.withLock { createGroupUnderlyingCallsCount = newValue } }
    }
    var createGroupCalled: Bool {
        return createGroupCallsCount > 0
    }
    private let createGroupReceivedRequestLock = NSLock()
    private nonisolated(unsafe) var createGroupUnderlyingReceivedRequest: SelectCreateGroupRequest?
    var createGroupReceivedRequest: SelectCreateGroupRequest? {
        get { createGroupReceivedRequestLock.withLock { createGroupUnderlyingReceivedRequest } }
        set { createGroupReceivedRequestLock.withLock { createGroupUnderlyingReceivedRequest = newValue } }
    }
    private let createGroupReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var createGroupUnderlyingReceivedInvocations: [SelectCreateGroupRequest] = []
    var createGroupReceivedInvocations: [SelectCreateGroupRequest] {
        get { createGroupReceivedInvocationsLock.withLock { createGroupUnderlyingReceivedInvocations } }
        set { createGroupReceivedInvocationsLock.withLock { createGroupUnderlyingReceivedInvocations = newValue } }
    }

    private let createGroupReturnValueLock = NSLock()
    private nonisolated(unsafe) var createGroupUnderlyingReturnValue: Result<SelectCreatedGroup, SelectAPIError>!
    var createGroupReturnValue: Result<SelectCreatedGroup, SelectAPIError>! {
        get { createGroupReturnValueLock.withLock { createGroupUnderlyingReturnValue } }
        set { createGroupReturnValueLock.withLock { createGroupUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var createGroupClosure: ((SelectCreateGroupRequest) async -> Result<SelectCreatedGroup, SelectAPIError>)?

    @concurrent func createGroup(_ request: SelectCreateGroupRequest) async -> Result<SelectCreatedGroup, SelectAPIError> {
        createGroupCallsCountLock.withLock { createGroupUnderlyingCallsCount += 1 }
        createGroupReceivedRequest = request
        createGroupReceivedInvocationsLock.withLock { createGroupUnderlyingReceivedInvocations.append(request) }
        if let createGroupClosure = createGroupClosure {
            return await createGroupClosure(request)
        } else {
            return createGroupReturnValue
        }
    }
    //MARK: - group

    private let groupIdCallsCountLock = NSLock()
    private nonisolated(unsafe) var groupIdUnderlyingCallsCount = 0
    var groupIdCallsCount: Int {
        get { groupIdCallsCountLock.withLock { groupIdUnderlyingCallsCount } }
        set { groupIdCallsCountLock.withLock { groupIdUnderlyingCallsCount = newValue } }
    }
    var groupIdCalled: Bool {
        return groupIdCallsCount > 0
    }
    private let groupIdReceivedIdLock = NSLock()
    private nonisolated(unsafe) var groupIdUnderlyingReceivedId: String?
    var groupIdReceivedId: String? {
        get { groupIdReceivedIdLock.withLock { groupIdUnderlyingReceivedId } }
        set { groupIdReceivedIdLock.withLock { groupIdUnderlyingReceivedId = newValue } }
    }
    private let groupIdReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var groupIdUnderlyingReceivedInvocations: [String] = []
    var groupIdReceivedInvocations: [String] {
        get { groupIdReceivedInvocationsLock.withLock { groupIdUnderlyingReceivedInvocations } }
        set { groupIdReceivedInvocationsLock.withLock { groupIdUnderlyingReceivedInvocations = newValue } }
    }

    private let groupIdReturnValueLock = NSLock()
    private nonisolated(unsafe) var groupIdUnderlyingReturnValue: Result<SelectGroup, SelectAPIError>!
    var groupIdReturnValue: Result<SelectGroup, SelectAPIError>! {
        get { groupIdReturnValueLock.withLock { groupIdUnderlyingReturnValue } }
        set { groupIdReturnValueLock.withLock { groupIdUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var groupIdClosure: ((String) async -> Result<SelectGroup, SelectAPIError>)?

    @concurrent func group(id: String) async -> Result<SelectGroup, SelectAPIError> {
        groupIdCallsCountLock.withLock { groupIdUnderlyingCallsCount += 1 }
        groupIdReceivedId = id
        groupIdReceivedInvocationsLock.withLock { groupIdUnderlyingReceivedInvocations.append(id) }
        if let groupIdClosure = groupIdClosure {
            return await groupIdClosure(id)
        } else {
            return groupIdReturnValue
        }
    }
    //MARK: - updateGroup

    private let updateGroupIdCityIDCallsCountLock = NSLock()
    private nonisolated(unsafe) var updateGroupIdCityIDUnderlyingCallsCount = 0
    var updateGroupIdCityIDCallsCount: Int {
        get { updateGroupIdCityIDCallsCountLock.withLock { updateGroupIdCityIDUnderlyingCallsCount } }
        set { updateGroupIdCityIDCallsCountLock.withLock { updateGroupIdCityIDUnderlyingCallsCount = newValue } }
    }
    var updateGroupIdCityIDCalled: Bool {
        return updateGroupIdCityIDCallsCount > 0
    }
    private let updateGroupIdCityIDReceivedArgumentsLock = NSLock()
    private nonisolated(unsafe) var updateGroupIdCityIDUnderlyingReceivedArguments: (id: String, cityID: String)?
    var updateGroupIdCityIDReceivedArguments: (id: String, cityID: String)? {
        get { updateGroupIdCityIDReceivedArgumentsLock.withLock { updateGroupIdCityIDUnderlyingReceivedArguments } }
        set { updateGroupIdCityIDReceivedArgumentsLock.withLock { updateGroupIdCityIDUnderlyingReceivedArguments = newValue } }
    }
    private let updateGroupIdCityIDReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var updateGroupIdCityIDUnderlyingReceivedInvocations: [(id: String, cityID: String)] = []
    var updateGroupIdCityIDReceivedInvocations: [(id: String, cityID: String)] {
        get { updateGroupIdCityIDReceivedInvocationsLock.withLock { updateGroupIdCityIDUnderlyingReceivedInvocations } }
        set { updateGroupIdCityIDReceivedInvocationsLock.withLock { updateGroupIdCityIDUnderlyingReceivedInvocations = newValue } }
    }

    private let updateGroupIdCityIDReturnValueLock = NSLock()
    private nonisolated(unsafe) var updateGroupIdCityIDUnderlyingReturnValue: Result<SelectGroup, SelectAPIError>!
    var updateGroupIdCityIDReturnValue: Result<SelectGroup, SelectAPIError>! {
        get { updateGroupIdCityIDReturnValueLock.withLock { updateGroupIdCityIDUnderlyingReturnValue } }
        set { updateGroupIdCityIDReturnValueLock.withLock { updateGroupIdCityIDUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var updateGroupIdCityIDClosure: ((String, String) async -> Result<SelectGroup, SelectAPIError>)?

    @concurrent func updateGroup(id: String, cityID: String) async -> Result<SelectGroup, SelectAPIError> {
        updateGroupIdCityIDCallsCountLock.withLock { updateGroupIdCityIDUnderlyingCallsCount += 1 }
        updateGroupIdCityIDReceivedArguments = (id: id, cityID: cityID)
        updateGroupIdCityIDReceivedInvocationsLock.withLock { updateGroupIdCityIDUnderlyingReceivedInvocations.append((id: id, cityID: cityID)) }
        if let updateGroupIdCityIDClosure = updateGroupIdCityIDClosure {
            return await updateGroupIdCityIDClosure(id, cityID)
        } else {
            return updateGroupIdCityIDReturnValue
        }
    }
    //MARK: - myGroups

    private let myGroupsCallsCountLock = NSLock()
    private nonisolated(unsafe) var myGroupsUnderlyingCallsCount = 0
    var myGroupsCallsCount: Int {
        get { myGroupsCallsCountLock.withLock { myGroupsUnderlyingCallsCount } }
        set { myGroupsCallsCountLock.withLock { myGroupsUnderlyingCallsCount = newValue } }
    }
    var myGroupsCalled: Bool {
        return myGroupsCallsCount > 0
    }

    private let myGroupsReturnValueLock = NSLock()
    private nonisolated(unsafe) var myGroupsUnderlyingReturnValue: Result<[SelectGroupSummary], SelectAPIError>!
    var myGroupsReturnValue: Result<[SelectGroupSummary], SelectAPIError>! {
        get { myGroupsReturnValueLock.withLock { myGroupsUnderlyingReturnValue } }
        set { myGroupsReturnValueLock.withLock { myGroupsUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var myGroupsClosure: (() async -> Result<[SelectGroupSummary], SelectAPIError>)?

    @concurrent func myGroups() async -> Result<[SelectGroupSummary], SelectAPIError> {
        myGroupsCallsCountLock.withLock { myGroupsUnderlyingCallsCount += 1 }
        if let myGroupsClosure = myGroupsClosure {
            return await myGroupsClosure()
        } else {
            return myGroupsReturnValue
        }
    }
    //MARK: - myRequests

    private let myRequestsCallsCountLock = NSLock()
    private nonisolated(unsafe) var myRequestsUnderlyingCallsCount = 0
    var myRequestsCallsCount: Int {
        get { myRequestsCallsCountLock.withLock { myRequestsUnderlyingCallsCount } }
        set { myRequestsCallsCountLock.withLock { myRequestsUnderlyingCallsCount = newValue } }
    }
    var myRequestsCalled: Bool {
        return myRequestsCallsCount > 0
    }

    private let myRequestsReturnValueLock = NSLock()
    private nonisolated(unsafe) var myRequestsUnderlyingReturnValue: Result<[SelectJoinRequest], SelectAPIError>!
    var myRequestsReturnValue: Result<[SelectJoinRequest], SelectAPIError>! {
        get { myRequestsReturnValueLock.withLock { myRequestsUnderlyingReturnValue } }
        set { myRequestsReturnValueLock.withLock { myRequestsUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var myRequestsClosure: (() async -> Result<[SelectJoinRequest], SelectAPIError>)?

    @concurrent func myRequests() async -> Result<[SelectJoinRequest], SelectAPIError> {
        myRequestsCallsCountLock.withLock { myRequestsUnderlyingCallsCount += 1 }
        if let myRequestsClosure = myRequestsClosure {
            return await myRequestsClosure()
        } else {
            return myRequestsReturnValue
        }
    }
    //MARK: - contactsConfiguration

    private let contactsConfigurationCallsCountLock = NSLock()
    private nonisolated(unsafe) var contactsConfigurationUnderlyingCallsCount = 0
    var contactsConfigurationCallsCount: Int {
        get { contactsConfigurationCallsCountLock.withLock { contactsConfigurationUnderlyingCallsCount } }
        set { contactsConfigurationCallsCountLock.withLock { contactsConfigurationUnderlyingCallsCount = newValue } }
    }
    var contactsConfigurationCalled: Bool {
        return contactsConfigurationCallsCount > 0
    }

    private let contactsConfigurationReturnValueLock = NSLock()
    private nonisolated(unsafe) var contactsConfigurationUnderlyingReturnValue: Result<SelectContactsConfiguration, SelectAPIError>!
    var contactsConfigurationReturnValue: Result<SelectContactsConfiguration, SelectAPIError>! {
        get { contactsConfigurationReturnValueLock.withLock { contactsConfigurationUnderlyingReturnValue } }
        set { contactsConfigurationReturnValueLock.withLock { contactsConfigurationUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var contactsConfigurationClosure: (() async -> Result<SelectContactsConfiguration, SelectAPIError>)?

    @concurrent func contactsConfiguration() async -> Result<SelectContactsConfiguration, SelectAPIError> {
        contactsConfigurationCallsCountLock.withLock { contactsConfigurationUnderlyingCallsCount += 1 }
        if let contactsConfigurationClosure = contactsConfigurationClosure {
            return await contactsConfigurationClosure()
        } else {
            return contactsConfigurationReturnValue
        }
    }
    //MARK: - matchContacts

    private let matchContactsPepperVersionHashesCallsCountLock = NSLock()
    private nonisolated(unsafe) var matchContactsPepperVersionHashesUnderlyingCallsCount = 0
    var matchContactsPepperVersionHashesCallsCount: Int {
        get { matchContactsPepperVersionHashesCallsCountLock.withLock { matchContactsPepperVersionHashesUnderlyingCallsCount } }
        set { matchContactsPepperVersionHashesCallsCountLock.withLock { matchContactsPepperVersionHashesUnderlyingCallsCount = newValue } }
    }
    var matchContactsPepperVersionHashesCalled: Bool {
        return matchContactsPepperVersionHashesCallsCount > 0
    }
    private let matchContactsPepperVersionHashesReceivedArgumentsLock = NSLock()
    private nonisolated(unsafe) var matchContactsPepperVersionHashesUnderlyingReceivedArguments: (pepperVersion: Int, hashes: [String])?
    var matchContactsPepperVersionHashesReceivedArguments: (pepperVersion: Int, hashes: [String])? {
        get { matchContactsPepperVersionHashesReceivedArgumentsLock.withLock { matchContactsPepperVersionHashesUnderlyingReceivedArguments } }
        set { matchContactsPepperVersionHashesReceivedArgumentsLock.withLock { matchContactsPepperVersionHashesUnderlyingReceivedArguments = newValue } }
    }
    private let matchContactsPepperVersionHashesReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var matchContactsPepperVersionHashesUnderlyingReceivedInvocations: [(pepperVersion: Int, hashes: [String])] = []
    var matchContactsPepperVersionHashesReceivedInvocations: [(pepperVersion: Int, hashes: [String])] {
        get { matchContactsPepperVersionHashesReceivedInvocationsLock.withLock { matchContactsPepperVersionHashesUnderlyingReceivedInvocations } }
        set { matchContactsPepperVersionHashesReceivedInvocationsLock.withLock { matchContactsPepperVersionHashesUnderlyingReceivedInvocations = newValue } }
    }

    private let matchContactsPepperVersionHashesReturnValueLock = NSLock()
    private nonisolated(unsafe) var matchContactsPepperVersionHashesUnderlyingReturnValue: Result<[SelectContactMatch], SelectAPIError>!
    var matchContactsPepperVersionHashesReturnValue: Result<[SelectContactMatch], SelectAPIError>! {
        get { matchContactsPepperVersionHashesReturnValueLock.withLock { matchContactsPepperVersionHashesUnderlyingReturnValue } }
        set { matchContactsPepperVersionHashesReturnValueLock.withLock { matchContactsPepperVersionHashesUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var matchContactsPepperVersionHashesClosure: ((Int, [String]) async -> Result<[SelectContactMatch], SelectAPIError>)?

    @concurrent func matchContacts(pepperVersion: Int, hashes: [String]) async -> Result<[SelectContactMatch], SelectAPIError> {
        matchContactsPepperVersionHashesCallsCountLock.withLock { matchContactsPepperVersionHashesUnderlyingCallsCount += 1 }
        matchContactsPepperVersionHashesReceivedArguments = (pepperVersion: pepperVersion, hashes: hashes)
        matchContactsPepperVersionHashesReceivedInvocationsLock.withLock { matchContactsPepperVersionHashesUnderlyingReceivedInvocations.append((pepperVersion: pepperVersion, hashes: hashes)) }
        if let matchContactsPepperVersionHashesClosure = matchContactsPepperVersionHashesClosure {
            return await matchContactsPepperVersionHashesClosure(pepperVersion, hashes)
        } else {
            return matchContactsPepperVersionHashesReturnValue
        }
    }
    //MARK: - searchPeople

    private let searchPeopleQueryLimitCallsCountLock = NSLock()
    private nonisolated(unsafe) var searchPeopleQueryLimitUnderlyingCallsCount = 0
    var searchPeopleQueryLimitCallsCount: Int {
        get { searchPeopleQueryLimitCallsCountLock.withLock { searchPeopleQueryLimitUnderlyingCallsCount } }
        set { searchPeopleQueryLimitCallsCountLock.withLock { searchPeopleQueryLimitUnderlyingCallsCount = newValue } }
    }
    var searchPeopleQueryLimitCalled: Bool {
        return searchPeopleQueryLimitCallsCount > 0
    }
    private let searchPeopleQueryLimitReceivedArgumentsLock = NSLock()
    private nonisolated(unsafe) var searchPeopleQueryLimitUnderlyingReceivedArguments: (query: String, limit: Int?)?
    var searchPeopleQueryLimitReceivedArguments: (query: String, limit: Int?)? {
        get { searchPeopleQueryLimitReceivedArgumentsLock.withLock { searchPeopleQueryLimitUnderlyingReceivedArguments } }
        set { searchPeopleQueryLimitReceivedArgumentsLock.withLock { searchPeopleQueryLimitUnderlyingReceivedArguments = newValue } }
    }
    private let searchPeopleQueryLimitReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var searchPeopleQueryLimitUnderlyingReceivedInvocations: [(query: String, limit: Int?)] = []
    var searchPeopleQueryLimitReceivedInvocations: [(query: String, limit: Int?)] {
        get { searchPeopleQueryLimitReceivedInvocationsLock.withLock { searchPeopleQueryLimitUnderlyingReceivedInvocations } }
        set { searchPeopleQueryLimitReceivedInvocationsLock.withLock { searchPeopleQueryLimitUnderlyingReceivedInvocations = newValue } }
    }

    private let searchPeopleQueryLimitReturnValueLock = NSLock()
    private nonisolated(unsafe) var searchPeopleQueryLimitUnderlyingReturnValue: Result<[SelectPersonResult], SelectAPIError>!
    var searchPeopleQueryLimitReturnValue: Result<[SelectPersonResult], SelectAPIError>! {
        get { searchPeopleQueryLimitReturnValueLock.withLock { searchPeopleQueryLimitUnderlyingReturnValue } }
        set { searchPeopleQueryLimitReturnValueLock.withLock { searchPeopleQueryLimitUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var searchPeopleQueryLimitClosure: ((String, Int?) async -> Result<[SelectPersonResult], SelectAPIError>)?

    @concurrent func searchPeople(query: String, limit: Int?) async -> Result<[SelectPersonResult], SelectAPIError> {
        searchPeopleQueryLimitCallsCountLock.withLock { searchPeopleQueryLimitUnderlyingCallsCount += 1 }
        searchPeopleQueryLimitReceivedArguments = (query: query, limit: limit)
        searchPeopleQueryLimitReceivedInvocationsLock.withLock { searchPeopleQueryLimitUnderlyingReceivedInvocations.append((query: query, limit: limit)) }
        if let searchPeopleQueryLimitClosure = searchPeopleQueryLimitClosure {
            return await searchPeopleQueryLimitClosure(query, limit)
        } else {
            return searchPeopleQueryLimitReturnValue
        }
    }
    //MARK: - createComplaint

    private let createComplaintAttachmentsCallsCountLock = NSLock()
    private nonisolated(unsafe) var createComplaintAttachmentsUnderlyingCallsCount = 0
    var createComplaintAttachmentsCallsCount: Int {
        get { createComplaintAttachmentsCallsCountLock.withLock { createComplaintAttachmentsUnderlyingCallsCount } }
        set { createComplaintAttachmentsCallsCountLock.withLock { createComplaintAttachmentsUnderlyingCallsCount = newValue } }
    }
    var createComplaintAttachmentsCalled: Bool {
        return createComplaintAttachmentsCallsCount > 0
    }
    private let createComplaintAttachmentsReceivedArgumentsLock = NSLock()
    private nonisolated(unsafe) var createComplaintAttachmentsUnderlyingReceivedArguments: (complaint: SelectComplaintRequest, attachments: [SelectComplaintAttachmentUpload])?
    var createComplaintAttachmentsReceivedArguments: (complaint: SelectComplaintRequest, attachments: [SelectComplaintAttachmentUpload])? {
        get { createComplaintAttachmentsReceivedArgumentsLock.withLock { createComplaintAttachmentsUnderlyingReceivedArguments } }
        set { createComplaintAttachmentsReceivedArgumentsLock.withLock { createComplaintAttachmentsUnderlyingReceivedArguments = newValue } }
    }
    private let createComplaintAttachmentsReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var createComplaintAttachmentsUnderlyingReceivedInvocations: [(complaint: SelectComplaintRequest, attachments: [SelectComplaintAttachmentUpload])] = []
    var createComplaintAttachmentsReceivedInvocations: [(complaint: SelectComplaintRequest, attachments: [SelectComplaintAttachmentUpload])] {
        get { createComplaintAttachmentsReceivedInvocationsLock.withLock { createComplaintAttachmentsUnderlyingReceivedInvocations } }
        set { createComplaintAttachmentsReceivedInvocationsLock.withLock { createComplaintAttachmentsUnderlyingReceivedInvocations = newValue } }
    }

    private let createComplaintAttachmentsReturnValueLock = NSLock()
    private nonisolated(unsafe) var createComplaintAttachmentsUnderlyingReturnValue: Result<String, SelectAPIError>!
    var createComplaintAttachmentsReturnValue: Result<String, SelectAPIError>! {
        get { createComplaintAttachmentsReturnValueLock.withLock { createComplaintAttachmentsUnderlyingReturnValue } }
        set { createComplaintAttachmentsReturnValueLock.withLock { createComplaintAttachmentsUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var createComplaintAttachmentsClosure: ((SelectComplaintRequest, [SelectComplaintAttachmentUpload]) async -> Result<String, SelectAPIError>)?

    @concurrent func createComplaint(_ complaint: SelectComplaintRequest, attachments: [SelectComplaintAttachmentUpload]) async -> Result<String, SelectAPIError> {
        createComplaintAttachmentsCallsCountLock.withLock { createComplaintAttachmentsUnderlyingCallsCount += 1 }
        createComplaintAttachmentsReceivedArguments = (complaint: complaint, attachments: attachments)
        createComplaintAttachmentsReceivedInvocationsLock.withLock { createComplaintAttachmentsUnderlyingReceivedInvocations.append((complaint: complaint, attachments: attachments)) }
        if let createComplaintAttachmentsClosure = createComplaintAttachmentsClosure {
            return await createComplaintAttachmentsClosure(complaint, attachments)
        } else {
            return createComplaintAttachmentsReturnValue
        }
    }
    //MARK: - adminUsers

    private let adminUsersQueryRoleStatusCursorLimitCallsCountLock = NSLock()
    private nonisolated(unsafe) var adminUsersQueryRoleStatusCursorLimitUnderlyingCallsCount = 0
    var adminUsersQueryRoleStatusCursorLimitCallsCount: Int {
        get { adminUsersQueryRoleStatusCursorLimitCallsCountLock.withLock { adminUsersQueryRoleStatusCursorLimitUnderlyingCallsCount } }
        set { adminUsersQueryRoleStatusCursorLimitCallsCountLock.withLock { adminUsersQueryRoleStatusCursorLimitUnderlyingCallsCount = newValue } }
    }
    var adminUsersQueryRoleStatusCursorLimitCalled: Bool {
        return adminUsersQueryRoleStatusCursorLimitCallsCount > 0
    }
    private let adminUsersQueryRoleStatusCursorLimitReceivedArgumentsLock = NSLock()
    private nonisolated(unsafe) var adminUsersQueryRoleStatusCursorLimitUnderlyingReceivedArguments: (query: String?, role: SelectPlatformRole?, status: SelectAdminUserStatus?, cursor: String?, limit: Int?)?
    var adminUsersQueryRoleStatusCursorLimitReceivedArguments: (query: String?, role: SelectPlatformRole?, status: SelectAdminUserStatus?, cursor: String?, limit: Int?)? {
        get { adminUsersQueryRoleStatusCursorLimitReceivedArgumentsLock.withLock { adminUsersQueryRoleStatusCursorLimitUnderlyingReceivedArguments } }
        set { adminUsersQueryRoleStatusCursorLimitReceivedArgumentsLock.withLock { adminUsersQueryRoleStatusCursorLimitUnderlyingReceivedArguments = newValue } }
    }
    private let adminUsersQueryRoleStatusCursorLimitReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var adminUsersQueryRoleStatusCursorLimitUnderlyingReceivedInvocations: [(query: String?, role: SelectPlatformRole?, status: SelectAdminUserStatus?, cursor: String?, limit: Int?)] = []
    var adminUsersQueryRoleStatusCursorLimitReceivedInvocations: [(query: String?, role: SelectPlatformRole?, status: SelectAdminUserStatus?, cursor: String?, limit: Int?)] {
        get { adminUsersQueryRoleStatusCursorLimitReceivedInvocationsLock.withLock { adminUsersQueryRoleStatusCursorLimitUnderlyingReceivedInvocations } }
        set { adminUsersQueryRoleStatusCursorLimitReceivedInvocationsLock.withLock { adminUsersQueryRoleStatusCursorLimitUnderlyingReceivedInvocations = newValue } }
    }

    private let adminUsersQueryRoleStatusCursorLimitReturnValueLock = NSLock()
    private nonisolated(unsafe) var adminUsersQueryRoleStatusCursorLimitUnderlyingReturnValue: Result<SelectAdminUserPage, SelectAPIError>!
    var adminUsersQueryRoleStatusCursorLimitReturnValue: Result<SelectAdminUserPage, SelectAPIError>! {
        get { adminUsersQueryRoleStatusCursorLimitReturnValueLock.withLock { adminUsersQueryRoleStatusCursorLimitUnderlyingReturnValue } }
        set { adminUsersQueryRoleStatusCursorLimitReturnValueLock.withLock { adminUsersQueryRoleStatusCursorLimitUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var adminUsersQueryRoleStatusCursorLimitClosure: ((String?, SelectPlatformRole?, SelectAdminUserStatus?, String?, Int?) async -> Result<SelectAdminUserPage, SelectAPIError>)?

    @concurrent func adminUsers(query: String?, role: SelectPlatformRole?, status: SelectAdminUserStatus?, cursor: String?, limit: Int?) async -> Result<SelectAdminUserPage, SelectAPIError> {
        adminUsersQueryRoleStatusCursorLimitCallsCountLock.withLock { adminUsersQueryRoleStatusCursorLimitUnderlyingCallsCount += 1 }
        adminUsersQueryRoleStatusCursorLimitReceivedArguments = (query: query, role: role, status: status, cursor: cursor, limit: limit)
        adminUsersQueryRoleStatusCursorLimitReceivedInvocationsLock.withLock { adminUsersQueryRoleStatusCursorLimitUnderlyingReceivedInvocations.append((query: query, role: role, status: status, cursor: cursor, limit: limit)) }
        if let adminUsersQueryRoleStatusCursorLimitClosure = adminUsersQueryRoleStatusCursorLimitClosure {
            return await adminUsersQueryRoleStatusCursorLimitClosure(query, role, status, cursor, limit)
        } else {
            return adminUsersQueryRoleStatusCursorLimitReturnValue
        }
    }
    //MARK: - adminUser

    private let adminUserIdCallsCountLock = NSLock()
    private nonisolated(unsafe) var adminUserIdUnderlyingCallsCount = 0
    var adminUserIdCallsCount: Int {
        get { adminUserIdCallsCountLock.withLock { adminUserIdUnderlyingCallsCount } }
        set { adminUserIdCallsCountLock.withLock { adminUserIdUnderlyingCallsCount = newValue } }
    }
    var adminUserIdCalled: Bool {
        return adminUserIdCallsCount > 0
    }
    private let adminUserIdReceivedIdLock = NSLock()
    private nonisolated(unsafe) var adminUserIdUnderlyingReceivedId: String?
    var adminUserIdReceivedId: String? {
        get { adminUserIdReceivedIdLock.withLock { adminUserIdUnderlyingReceivedId } }
        set { adminUserIdReceivedIdLock.withLock { adminUserIdUnderlyingReceivedId = newValue } }
    }
    private let adminUserIdReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var adminUserIdUnderlyingReceivedInvocations: [String] = []
    var adminUserIdReceivedInvocations: [String] {
        get { adminUserIdReceivedInvocationsLock.withLock { adminUserIdUnderlyingReceivedInvocations } }
        set { adminUserIdReceivedInvocationsLock.withLock { adminUserIdUnderlyingReceivedInvocations = newValue } }
    }

    private let adminUserIdReturnValueLock = NSLock()
    private nonisolated(unsafe) var adminUserIdUnderlyingReturnValue: Result<SelectAdminUser, SelectAPIError>!
    var adminUserIdReturnValue: Result<SelectAdminUser, SelectAPIError>! {
        get { adminUserIdReturnValueLock.withLock { adminUserIdUnderlyingReturnValue } }
        set { adminUserIdReturnValueLock.withLock { adminUserIdUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var adminUserIdClosure: ((String) async -> Result<SelectAdminUser, SelectAPIError>)?

    @concurrent func adminUser(id: String) async -> Result<SelectAdminUser, SelectAPIError> {
        adminUserIdCallsCountLock.withLock { adminUserIdUnderlyingCallsCount += 1 }
        adminUserIdReceivedId = id
        adminUserIdReceivedInvocationsLock.withLock { adminUserIdUnderlyingReceivedInvocations.append(id) }
        if let adminUserIdClosure = adminUserIdClosure {
            return await adminUserIdClosure(id)
        } else {
            return adminUserIdReturnValue
        }
    }
    //MARK: - adminSetUserRole

    private let adminSetUserRoleUserIDRoleCallsCountLock = NSLock()
    private nonisolated(unsafe) var adminSetUserRoleUserIDRoleUnderlyingCallsCount = 0
    var adminSetUserRoleUserIDRoleCallsCount: Int {
        get { adminSetUserRoleUserIDRoleCallsCountLock.withLock { adminSetUserRoleUserIDRoleUnderlyingCallsCount } }
        set { adminSetUserRoleUserIDRoleCallsCountLock.withLock { adminSetUserRoleUserIDRoleUnderlyingCallsCount = newValue } }
    }
    var adminSetUserRoleUserIDRoleCalled: Bool {
        return adminSetUserRoleUserIDRoleCallsCount > 0
    }
    private let adminSetUserRoleUserIDRoleReceivedArgumentsLock = NSLock()
    private nonisolated(unsafe) var adminSetUserRoleUserIDRoleUnderlyingReceivedArguments: (userID: String, role: SelectSelfAssignedRole)?
    var adminSetUserRoleUserIDRoleReceivedArguments: (userID: String, role: SelectSelfAssignedRole)? {
        get { adminSetUserRoleUserIDRoleReceivedArgumentsLock.withLock { adminSetUserRoleUserIDRoleUnderlyingReceivedArguments } }
        set { adminSetUserRoleUserIDRoleReceivedArgumentsLock.withLock { adminSetUserRoleUserIDRoleUnderlyingReceivedArguments = newValue } }
    }
    private let adminSetUserRoleUserIDRoleReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var adminSetUserRoleUserIDRoleUnderlyingReceivedInvocations: [(userID: String, role: SelectSelfAssignedRole)] = []
    var adminSetUserRoleUserIDRoleReceivedInvocations: [(userID: String, role: SelectSelfAssignedRole)] {
        get { adminSetUserRoleUserIDRoleReceivedInvocationsLock.withLock { adminSetUserRoleUserIDRoleUnderlyingReceivedInvocations } }
        set { adminSetUserRoleUserIDRoleReceivedInvocationsLock.withLock { adminSetUserRoleUserIDRoleUnderlyingReceivedInvocations = newValue } }
    }

    private let adminSetUserRoleUserIDRoleReturnValueLock = NSLock()
    private nonisolated(unsafe) var adminSetUserRoleUserIDRoleUnderlyingReturnValue: Result<SelectAdminUser, SelectAPIError>!
    var adminSetUserRoleUserIDRoleReturnValue: Result<SelectAdminUser, SelectAPIError>! {
        get { adminSetUserRoleUserIDRoleReturnValueLock.withLock { adminSetUserRoleUserIDRoleUnderlyingReturnValue } }
        set { adminSetUserRoleUserIDRoleReturnValueLock.withLock { adminSetUserRoleUserIDRoleUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var adminSetUserRoleUserIDRoleClosure: ((String, SelectSelfAssignedRole) async -> Result<SelectAdminUser, SelectAPIError>)?

    @concurrent func adminSetUserRole(userID: String, role: SelectSelfAssignedRole) async -> Result<SelectAdminUser, SelectAPIError> {
        adminSetUserRoleUserIDRoleCallsCountLock.withLock { adminSetUserRoleUserIDRoleUnderlyingCallsCount += 1 }
        adminSetUserRoleUserIDRoleReceivedArguments = (userID: userID, role: role)
        adminSetUserRoleUserIDRoleReceivedInvocationsLock.withLock { adminSetUserRoleUserIDRoleUnderlyingReceivedInvocations.append((userID: userID, role: role)) }
        if let adminSetUserRoleUserIDRoleClosure = adminSetUserRoleUserIDRoleClosure {
            return await adminSetUserRoleUserIDRoleClosure(userID, role)
        } else {
            return adminSetUserRoleUserIDRoleReturnValue
        }
    }
    //MARK: - adminBlockUser

    private let adminBlockUserIdReasonCallsCountLock = NSLock()
    private nonisolated(unsafe) var adminBlockUserIdReasonUnderlyingCallsCount = 0
    var adminBlockUserIdReasonCallsCount: Int {
        get { adminBlockUserIdReasonCallsCountLock.withLock { adminBlockUserIdReasonUnderlyingCallsCount } }
        set { adminBlockUserIdReasonCallsCountLock.withLock { adminBlockUserIdReasonUnderlyingCallsCount = newValue } }
    }
    var adminBlockUserIdReasonCalled: Bool {
        return adminBlockUserIdReasonCallsCount > 0
    }
    private let adminBlockUserIdReasonReceivedArgumentsLock = NSLock()
    private nonisolated(unsafe) var adminBlockUserIdReasonUnderlyingReceivedArguments: (id: String, reason: String)?
    var adminBlockUserIdReasonReceivedArguments: (id: String, reason: String)? {
        get { adminBlockUserIdReasonReceivedArgumentsLock.withLock { adminBlockUserIdReasonUnderlyingReceivedArguments } }
        set { adminBlockUserIdReasonReceivedArgumentsLock.withLock { adminBlockUserIdReasonUnderlyingReceivedArguments = newValue } }
    }
    private let adminBlockUserIdReasonReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var adminBlockUserIdReasonUnderlyingReceivedInvocations: [(id: String, reason: String)] = []
    var adminBlockUserIdReasonReceivedInvocations: [(id: String, reason: String)] {
        get { adminBlockUserIdReasonReceivedInvocationsLock.withLock { adminBlockUserIdReasonUnderlyingReceivedInvocations } }
        set { adminBlockUserIdReasonReceivedInvocationsLock.withLock { adminBlockUserIdReasonUnderlyingReceivedInvocations = newValue } }
    }

    private let adminBlockUserIdReasonReturnValueLock = NSLock()
    private nonisolated(unsafe) var adminBlockUserIdReasonUnderlyingReturnValue: Result<SelectAdminUser, SelectAPIError>!
    var adminBlockUserIdReasonReturnValue: Result<SelectAdminUser, SelectAPIError>! {
        get { adminBlockUserIdReasonReturnValueLock.withLock { adminBlockUserIdReasonUnderlyingReturnValue } }
        set { adminBlockUserIdReasonReturnValueLock.withLock { adminBlockUserIdReasonUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var adminBlockUserIdReasonClosure: ((String, String) async -> Result<SelectAdminUser, SelectAPIError>)?

    @concurrent func adminBlockUser(id: String, reason: String) async -> Result<SelectAdminUser, SelectAPIError> {
        adminBlockUserIdReasonCallsCountLock.withLock { adminBlockUserIdReasonUnderlyingCallsCount += 1 }
        adminBlockUserIdReasonReceivedArguments = (id: id, reason: reason)
        adminBlockUserIdReasonReceivedInvocationsLock.withLock { adminBlockUserIdReasonUnderlyingReceivedInvocations.append((id: id, reason: reason)) }
        if let adminBlockUserIdReasonClosure = adminBlockUserIdReasonClosure {
            return await adminBlockUserIdReasonClosure(id, reason)
        } else {
            return adminBlockUserIdReasonReturnValue
        }
    }
    //MARK: - adminUnblockUser

    private let adminUnblockUserIdCallsCountLock = NSLock()
    private nonisolated(unsafe) var adminUnblockUserIdUnderlyingCallsCount = 0
    var adminUnblockUserIdCallsCount: Int {
        get { adminUnblockUserIdCallsCountLock.withLock { adminUnblockUserIdUnderlyingCallsCount } }
        set { adminUnblockUserIdCallsCountLock.withLock { adminUnblockUserIdUnderlyingCallsCount = newValue } }
    }
    var adminUnblockUserIdCalled: Bool {
        return adminUnblockUserIdCallsCount > 0
    }
    private let adminUnblockUserIdReceivedIdLock = NSLock()
    private nonisolated(unsafe) var adminUnblockUserIdUnderlyingReceivedId: String?
    var adminUnblockUserIdReceivedId: String? {
        get { adminUnblockUserIdReceivedIdLock.withLock { adminUnblockUserIdUnderlyingReceivedId } }
        set { adminUnblockUserIdReceivedIdLock.withLock { adminUnblockUserIdUnderlyingReceivedId = newValue } }
    }
    private let adminUnblockUserIdReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var adminUnblockUserIdUnderlyingReceivedInvocations: [String] = []
    var adminUnblockUserIdReceivedInvocations: [String] {
        get { adminUnblockUserIdReceivedInvocationsLock.withLock { adminUnblockUserIdUnderlyingReceivedInvocations } }
        set { adminUnblockUserIdReceivedInvocationsLock.withLock { adminUnblockUserIdUnderlyingReceivedInvocations = newValue } }
    }

    private let adminUnblockUserIdReturnValueLock = NSLock()
    private nonisolated(unsafe) var adminUnblockUserIdUnderlyingReturnValue: Result<SelectAdminUser, SelectAPIError>!
    var adminUnblockUserIdReturnValue: Result<SelectAdminUser, SelectAPIError>! {
        get { adminUnblockUserIdReturnValueLock.withLock { adminUnblockUserIdUnderlyingReturnValue } }
        set { adminUnblockUserIdReturnValueLock.withLock { adminUnblockUserIdUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var adminUnblockUserIdClosure: ((String) async -> Result<SelectAdminUser, SelectAPIError>)?

    @concurrent func adminUnblockUser(id: String) async -> Result<SelectAdminUser, SelectAPIError> {
        adminUnblockUserIdCallsCountLock.withLock { adminUnblockUserIdUnderlyingCallsCount += 1 }
        adminUnblockUserIdReceivedId = id
        adminUnblockUserIdReceivedInvocationsLock.withLock { adminUnblockUserIdUnderlyingReceivedInvocations.append(id) }
        if let adminUnblockUserIdClosure = adminUnblockUserIdClosure {
            return await adminUnblockUserIdClosure(id)
        } else {
            return adminUnblockUserIdReturnValue
        }
    }
    //MARK: - adminComplaints

    private let adminComplaintsStatusCursorLimitCallsCountLock = NSLock()
    private nonisolated(unsafe) var adminComplaintsStatusCursorLimitUnderlyingCallsCount = 0
    var adminComplaintsStatusCursorLimitCallsCount: Int {
        get { adminComplaintsStatusCursorLimitCallsCountLock.withLock { adminComplaintsStatusCursorLimitUnderlyingCallsCount } }
        set { adminComplaintsStatusCursorLimitCallsCountLock.withLock { adminComplaintsStatusCursorLimitUnderlyingCallsCount = newValue } }
    }
    var adminComplaintsStatusCursorLimitCalled: Bool {
        return adminComplaintsStatusCursorLimitCallsCount > 0
    }
    private let adminComplaintsStatusCursorLimitReceivedArgumentsLock = NSLock()
    private nonisolated(unsafe) var adminComplaintsStatusCursorLimitUnderlyingReceivedArguments: (status: SelectComplaintStatus?, cursor: String?, limit: Int?)?
    var adminComplaintsStatusCursorLimitReceivedArguments: (status: SelectComplaintStatus?, cursor: String?, limit: Int?)? {
        get { adminComplaintsStatusCursorLimitReceivedArgumentsLock.withLock { adminComplaintsStatusCursorLimitUnderlyingReceivedArguments } }
        set { adminComplaintsStatusCursorLimitReceivedArgumentsLock.withLock { adminComplaintsStatusCursorLimitUnderlyingReceivedArguments = newValue } }
    }
    private let adminComplaintsStatusCursorLimitReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var adminComplaintsStatusCursorLimitUnderlyingReceivedInvocations: [(status: SelectComplaintStatus?, cursor: String?, limit: Int?)] = []
    var adminComplaintsStatusCursorLimitReceivedInvocations: [(status: SelectComplaintStatus?, cursor: String?, limit: Int?)] {
        get { adminComplaintsStatusCursorLimitReceivedInvocationsLock.withLock { adminComplaintsStatusCursorLimitUnderlyingReceivedInvocations } }
        set { adminComplaintsStatusCursorLimitReceivedInvocationsLock.withLock { adminComplaintsStatusCursorLimitUnderlyingReceivedInvocations = newValue } }
    }

    private let adminComplaintsStatusCursorLimitReturnValueLock = NSLock()
    private nonisolated(unsafe) var adminComplaintsStatusCursorLimitUnderlyingReturnValue: Result<SelectComplaintPage, SelectAPIError>!
    var adminComplaintsStatusCursorLimitReturnValue: Result<SelectComplaintPage, SelectAPIError>! {
        get { adminComplaintsStatusCursorLimitReturnValueLock.withLock { adminComplaintsStatusCursorLimitUnderlyingReturnValue } }
        set { adminComplaintsStatusCursorLimitReturnValueLock.withLock { adminComplaintsStatusCursorLimitUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var adminComplaintsStatusCursorLimitClosure: ((SelectComplaintStatus?, String?, Int?) async -> Result<SelectComplaintPage, SelectAPIError>)?

    @concurrent func adminComplaints(status: SelectComplaintStatus?, cursor: String?, limit: Int?) async -> Result<SelectComplaintPage, SelectAPIError> {
        adminComplaintsStatusCursorLimitCallsCountLock.withLock { adminComplaintsStatusCursorLimitUnderlyingCallsCount += 1 }
        adminComplaintsStatusCursorLimitReceivedArguments = (status: status, cursor: cursor, limit: limit)
        adminComplaintsStatusCursorLimitReceivedInvocationsLock.withLock { adminComplaintsStatusCursorLimitUnderlyingReceivedInvocations.append((status: status, cursor: cursor, limit: limit)) }
        if let adminComplaintsStatusCursorLimitClosure = adminComplaintsStatusCursorLimitClosure {
            return await adminComplaintsStatusCursorLimitClosure(status, cursor, limit)
        } else {
            return adminComplaintsStatusCursorLimitReturnValue
        }
    }
    //MARK: - adminComplaint

    private let adminComplaintIdCallsCountLock = NSLock()
    private nonisolated(unsafe) var adminComplaintIdUnderlyingCallsCount = 0
    var adminComplaintIdCallsCount: Int {
        get { adminComplaintIdCallsCountLock.withLock { adminComplaintIdUnderlyingCallsCount } }
        set { adminComplaintIdCallsCountLock.withLock { adminComplaintIdUnderlyingCallsCount = newValue } }
    }
    var adminComplaintIdCalled: Bool {
        return adminComplaintIdCallsCount > 0
    }
    private let adminComplaintIdReceivedIdLock = NSLock()
    private nonisolated(unsafe) var adminComplaintIdUnderlyingReceivedId: String?
    var adminComplaintIdReceivedId: String? {
        get { adminComplaintIdReceivedIdLock.withLock { adminComplaintIdUnderlyingReceivedId } }
        set { adminComplaintIdReceivedIdLock.withLock { adminComplaintIdUnderlyingReceivedId = newValue } }
    }
    private let adminComplaintIdReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var adminComplaintIdUnderlyingReceivedInvocations: [String] = []
    var adminComplaintIdReceivedInvocations: [String] {
        get { adminComplaintIdReceivedInvocationsLock.withLock { adminComplaintIdUnderlyingReceivedInvocations } }
        set { adminComplaintIdReceivedInvocationsLock.withLock { adminComplaintIdUnderlyingReceivedInvocations = newValue } }
    }

    private let adminComplaintIdReturnValueLock = NSLock()
    private nonisolated(unsafe) var adminComplaintIdUnderlyingReturnValue: Result<SelectComplaint, SelectAPIError>!
    var adminComplaintIdReturnValue: Result<SelectComplaint, SelectAPIError>! {
        get { adminComplaintIdReturnValueLock.withLock { adminComplaintIdUnderlyingReturnValue } }
        set { adminComplaintIdReturnValueLock.withLock { adminComplaintIdUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var adminComplaintIdClosure: ((String) async -> Result<SelectComplaint, SelectAPIError>)?

    @concurrent func adminComplaint(id: String) async -> Result<SelectComplaint, SelectAPIError> {
        adminComplaintIdCallsCountLock.withLock { adminComplaintIdUnderlyingCallsCount += 1 }
        adminComplaintIdReceivedId = id
        adminComplaintIdReceivedInvocationsLock.withLock { adminComplaintIdUnderlyingReceivedInvocations.append(id) }
        if let adminComplaintIdClosure = adminComplaintIdClosure {
            return await adminComplaintIdClosure(id)
        } else {
            return adminComplaintIdReturnValue
        }
    }
    //MARK: - adminUpdateComplaint

    private let adminUpdateComplaintIdStatusResolutionCallsCountLock = NSLock()
    private nonisolated(unsafe) var adminUpdateComplaintIdStatusResolutionUnderlyingCallsCount = 0
    var adminUpdateComplaintIdStatusResolutionCallsCount: Int {
        get { adminUpdateComplaintIdStatusResolutionCallsCountLock.withLock { adminUpdateComplaintIdStatusResolutionUnderlyingCallsCount } }
        set { adminUpdateComplaintIdStatusResolutionCallsCountLock.withLock { adminUpdateComplaintIdStatusResolutionUnderlyingCallsCount = newValue } }
    }
    var adminUpdateComplaintIdStatusResolutionCalled: Bool {
        return adminUpdateComplaintIdStatusResolutionCallsCount > 0
    }
    private let adminUpdateComplaintIdStatusResolutionReceivedArgumentsLock = NSLock()
    private nonisolated(unsafe) var adminUpdateComplaintIdStatusResolutionUnderlyingReceivedArguments: (id: String, status: SelectComplaintStatus, resolution: String?)?
    var adminUpdateComplaintIdStatusResolutionReceivedArguments: (id: String, status: SelectComplaintStatus, resolution: String?)? {
        get { adminUpdateComplaintIdStatusResolutionReceivedArgumentsLock.withLock { adminUpdateComplaintIdStatusResolutionUnderlyingReceivedArguments } }
        set { adminUpdateComplaintIdStatusResolutionReceivedArgumentsLock.withLock { adminUpdateComplaintIdStatusResolutionUnderlyingReceivedArguments = newValue } }
    }
    private let adminUpdateComplaintIdStatusResolutionReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var adminUpdateComplaintIdStatusResolutionUnderlyingReceivedInvocations: [(id: String, status: SelectComplaintStatus, resolution: String?)] = []
    var adminUpdateComplaintIdStatusResolutionReceivedInvocations: [(id: String, status: SelectComplaintStatus, resolution: String?)] {
        get { adminUpdateComplaintIdStatusResolutionReceivedInvocationsLock.withLock { adminUpdateComplaintIdStatusResolutionUnderlyingReceivedInvocations } }
        set { adminUpdateComplaintIdStatusResolutionReceivedInvocationsLock.withLock { adminUpdateComplaintIdStatusResolutionUnderlyingReceivedInvocations = newValue } }
    }

    private let adminUpdateComplaintIdStatusResolutionReturnValueLock = NSLock()
    private nonisolated(unsafe) var adminUpdateComplaintIdStatusResolutionUnderlyingReturnValue: Result<SelectComplaint, SelectAPIError>!
    var adminUpdateComplaintIdStatusResolutionReturnValue: Result<SelectComplaint, SelectAPIError>! {
        get { adminUpdateComplaintIdStatusResolutionReturnValueLock.withLock { adminUpdateComplaintIdStatusResolutionUnderlyingReturnValue } }
        set { adminUpdateComplaintIdStatusResolutionReturnValueLock.withLock { adminUpdateComplaintIdStatusResolutionUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var adminUpdateComplaintIdStatusResolutionClosure: ((String, SelectComplaintStatus, String?) async -> Result<SelectComplaint, SelectAPIError>)?

    @concurrent func adminUpdateComplaint(id: String, status: SelectComplaintStatus, resolution: String?) async -> Result<SelectComplaint, SelectAPIError> {
        adminUpdateComplaintIdStatusResolutionCallsCountLock.withLock { adminUpdateComplaintIdStatusResolutionUnderlyingCallsCount += 1 }
        adminUpdateComplaintIdStatusResolutionReceivedArguments = (id: id, status: status, resolution: resolution)
        adminUpdateComplaintIdStatusResolutionReceivedInvocationsLock.withLock { adminUpdateComplaintIdStatusResolutionUnderlyingReceivedInvocations.append((id: id, status: status, resolution: resolution)) }
        if let adminUpdateComplaintIdStatusResolutionClosure = adminUpdateComplaintIdStatusResolutionClosure {
            return await adminUpdateComplaintIdStatusResolutionClosure(id, status, resolution)
        } else {
            return adminUpdateComplaintIdStatusResolutionReturnValue
        }
    }
    //MARK: - adminComplaintAttachment

    private let adminComplaintAttachmentComplaintIDAttachmentIDCallsCountLock = NSLock()
    private nonisolated(unsafe) var adminComplaintAttachmentComplaintIDAttachmentIDUnderlyingCallsCount = 0
    var adminComplaintAttachmentComplaintIDAttachmentIDCallsCount: Int {
        get { adminComplaintAttachmentComplaintIDAttachmentIDCallsCountLock.withLock { adminComplaintAttachmentComplaintIDAttachmentIDUnderlyingCallsCount } }
        set { adminComplaintAttachmentComplaintIDAttachmentIDCallsCountLock.withLock { adminComplaintAttachmentComplaintIDAttachmentIDUnderlyingCallsCount = newValue } }
    }
    var adminComplaintAttachmentComplaintIDAttachmentIDCalled: Bool {
        return adminComplaintAttachmentComplaintIDAttachmentIDCallsCount > 0
    }
    private let adminComplaintAttachmentComplaintIDAttachmentIDReceivedArgumentsLock = NSLock()
    private nonisolated(unsafe) var adminComplaintAttachmentComplaintIDAttachmentIDUnderlyingReceivedArguments: (complaintID: String, attachmentID: String)?
    var adminComplaintAttachmentComplaintIDAttachmentIDReceivedArguments: (complaintID: String, attachmentID: String)? {
        get { adminComplaintAttachmentComplaintIDAttachmentIDReceivedArgumentsLock.withLock { adminComplaintAttachmentComplaintIDAttachmentIDUnderlyingReceivedArguments } }
        set { adminComplaintAttachmentComplaintIDAttachmentIDReceivedArgumentsLock.withLock { adminComplaintAttachmentComplaintIDAttachmentIDUnderlyingReceivedArguments = newValue } }
    }
    private let adminComplaintAttachmentComplaintIDAttachmentIDReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var adminComplaintAttachmentComplaintIDAttachmentIDUnderlyingReceivedInvocations: [(complaintID: String, attachmentID: String)] = []
    var adminComplaintAttachmentComplaintIDAttachmentIDReceivedInvocations: [(complaintID: String, attachmentID: String)] {
        get { adminComplaintAttachmentComplaintIDAttachmentIDReceivedInvocationsLock.withLock { adminComplaintAttachmentComplaintIDAttachmentIDUnderlyingReceivedInvocations } }
        set { adminComplaintAttachmentComplaintIDAttachmentIDReceivedInvocationsLock.withLock { adminComplaintAttachmentComplaintIDAttachmentIDUnderlyingReceivedInvocations = newValue } }
    }

    private let adminComplaintAttachmentComplaintIDAttachmentIDReturnValueLock = NSLock()
    private nonisolated(unsafe) var adminComplaintAttachmentComplaintIDAttachmentIDUnderlyingReturnValue: Result<Data, SelectAPIError>!
    var adminComplaintAttachmentComplaintIDAttachmentIDReturnValue: Result<Data, SelectAPIError>! {
        get { adminComplaintAttachmentComplaintIDAttachmentIDReturnValueLock.withLock { adminComplaintAttachmentComplaintIDAttachmentIDUnderlyingReturnValue } }
        set { adminComplaintAttachmentComplaintIDAttachmentIDReturnValueLock.withLock { adminComplaintAttachmentComplaintIDAttachmentIDUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var adminComplaintAttachmentComplaintIDAttachmentIDClosure: ((String, String) async -> Result<Data, SelectAPIError>)?

    @concurrent func adminComplaintAttachment(complaintID: String, attachmentID: String) async -> Result<Data, SelectAPIError> {
        adminComplaintAttachmentComplaintIDAttachmentIDCallsCountLock.withLock { adminComplaintAttachmentComplaintIDAttachmentIDUnderlyingCallsCount += 1 }
        adminComplaintAttachmentComplaintIDAttachmentIDReceivedArguments = (complaintID: complaintID, attachmentID: attachmentID)
        adminComplaintAttachmentComplaintIDAttachmentIDReceivedInvocationsLock.withLock { adminComplaintAttachmentComplaintIDAttachmentIDUnderlyingReceivedInvocations.append((complaintID: complaintID, attachmentID: attachmentID)) }
        if let adminComplaintAttachmentComplaintIDAttachmentIDClosure = adminComplaintAttachmentComplaintIDAttachmentIDClosure {
            return await adminComplaintAttachmentComplaintIDAttachmentIDClosure(complaintID, attachmentID)
        } else {
            return adminComplaintAttachmentComplaintIDAttachmentIDReturnValue
        }
    }
    //MARK: - adminAuditLog

    private let adminAuditLogActorIDCursorLimitCallsCountLock = NSLock()
    private nonisolated(unsafe) var adminAuditLogActorIDCursorLimitUnderlyingCallsCount = 0
    var adminAuditLogActorIDCursorLimitCallsCount: Int {
        get { adminAuditLogActorIDCursorLimitCallsCountLock.withLock { adminAuditLogActorIDCursorLimitUnderlyingCallsCount } }
        set { adminAuditLogActorIDCursorLimitCallsCountLock.withLock { adminAuditLogActorIDCursorLimitUnderlyingCallsCount = newValue } }
    }
    var adminAuditLogActorIDCursorLimitCalled: Bool {
        return adminAuditLogActorIDCursorLimitCallsCount > 0
    }
    private let adminAuditLogActorIDCursorLimitReceivedArgumentsLock = NSLock()
    private nonisolated(unsafe) var adminAuditLogActorIDCursorLimitUnderlyingReceivedArguments: (actorID: String?, cursor: String?, limit: Int?)?
    var adminAuditLogActorIDCursorLimitReceivedArguments: (actorID: String?, cursor: String?, limit: Int?)? {
        get { adminAuditLogActorIDCursorLimitReceivedArgumentsLock.withLock { adminAuditLogActorIDCursorLimitUnderlyingReceivedArguments } }
        set { adminAuditLogActorIDCursorLimitReceivedArgumentsLock.withLock { adminAuditLogActorIDCursorLimitUnderlyingReceivedArguments = newValue } }
    }
    private let adminAuditLogActorIDCursorLimitReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var adminAuditLogActorIDCursorLimitUnderlyingReceivedInvocations: [(actorID: String?, cursor: String?, limit: Int?)] = []
    var adminAuditLogActorIDCursorLimitReceivedInvocations: [(actorID: String?, cursor: String?, limit: Int?)] {
        get { adminAuditLogActorIDCursorLimitReceivedInvocationsLock.withLock { adminAuditLogActorIDCursorLimitUnderlyingReceivedInvocations } }
        set { adminAuditLogActorIDCursorLimitReceivedInvocationsLock.withLock { adminAuditLogActorIDCursorLimitUnderlyingReceivedInvocations = newValue } }
    }

    private let adminAuditLogActorIDCursorLimitReturnValueLock = NSLock()
    private nonisolated(unsafe) var adminAuditLogActorIDCursorLimitUnderlyingReturnValue: Result<SelectAuditLogPage, SelectAPIError>!
    var adminAuditLogActorIDCursorLimitReturnValue: Result<SelectAuditLogPage, SelectAPIError>! {
        get { adminAuditLogActorIDCursorLimitReturnValueLock.withLock { adminAuditLogActorIDCursorLimitUnderlyingReturnValue } }
        set { adminAuditLogActorIDCursorLimitReturnValueLock.withLock { adminAuditLogActorIDCursorLimitUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var adminAuditLogActorIDCursorLimitClosure: ((String?, String?, Int?) async -> Result<SelectAuditLogPage, SelectAPIError>)?

    @concurrent func adminAuditLog(actorID: String?, cursor: String?, limit: Int?) async -> Result<SelectAuditLogPage, SelectAPIError> {
        adminAuditLogActorIDCursorLimitCallsCountLock.withLock { adminAuditLogActorIDCursorLimitUnderlyingCallsCount += 1 }
        adminAuditLogActorIDCursorLimitReceivedArguments = (actorID: actorID, cursor: cursor, limit: limit)
        adminAuditLogActorIDCursorLimitReceivedInvocationsLock.withLock { adminAuditLogActorIDCursorLimitUnderlyingReceivedInvocations.append((actorID: actorID, cursor: cursor, limit: limit)) }
        if let adminAuditLogActorIDCursorLimitClosure = adminAuditLogActorIDCursorLimitClosure {
            return await adminAuditLogActorIDCursorLimitClosure(actorID, cursor, limit)
        } else {
            return adminAuditLogActorIDCursorLimitReturnValue
        }
    }
    //MARK: - adminSettings

    private let adminSettingsCallsCountLock = NSLock()
    private nonisolated(unsafe) var adminSettingsUnderlyingCallsCount = 0
    var adminSettingsCallsCount: Int {
        get { adminSettingsCallsCountLock.withLock { adminSettingsUnderlyingCallsCount } }
        set { adminSettingsCallsCountLock.withLock { adminSettingsUnderlyingCallsCount = newValue } }
    }
    var adminSettingsCalled: Bool {
        return adminSettingsCallsCount > 0
    }

    private let adminSettingsReturnValueLock = NSLock()
    private nonisolated(unsafe) var adminSettingsUnderlyingReturnValue: Result<SelectPlatformSettings, SelectAPIError>!
    var adminSettingsReturnValue: Result<SelectPlatformSettings, SelectAPIError>! {
        get { adminSettingsReturnValueLock.withLock { adminSettingsUnderlyingReturnValue } }
        set { adminSettingsReturnValueLock.withLock { adminSettingsUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var adminSettingsClosure: (() async -> Result<SelectPlatformSettings, SelectAPIError>)?

    @concurrent func adminSettings() async -> Result<SelectPlatformSettings, SelectAPIError> {
        adminSettingsCallsCountLock.withLock { adminSettingsUnderlyingCallsCount += 1 }
        if let adminSettingsClosure = adminSettingsClosure {
            return await adminSettingsClosure()
        } else {
            return adminSettingsReturnValue
        }
    }
    //MARK: - adminUpdateSettings

    private let adminUpdateSettingsCallsCountLock = NSLock()
    private nonisolated(unsafe) var adminUpdateSettingsUnderlyingCallsCount = 0
    var adminUpdateSettingsCallsCount: Int {
        get { adminUpdateSettingsCallsCountLock.withLock { adminUpdateSettingsUnderlyingCallsCount } }
        set { adminUpdateSettingsCallsCountLock.withLock { adminUpdateSettingsUnderlyingCallsCount = newValue } }
    }
    var adminUpdateSettingsCalled: Bool {
        return adminUpdateSettingsCallsCount > 0
    }
    private let adminUpdateSettingsReceivedSettingsLock = NSLock()
    private nonisolated(unsafe) var adminUpdateSettingsUnderlyingReceivedSettings: SelectPlatformSettings?
    var adminUpdateSettingsReceivedSettings: SelectPlatformSettings? {
        get { adminUpdateSettingsReceivedSettingsLock.withLock { adminUpdateSettingsUnderlyingReceivedSettings } }
        set { adminUpdateSettingsReceivedSettingsLock.withLock { adminUpdateSettingsUnderlyingReceivedSettings = newValue } }
    }
    private let adminUpdateSettingsReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var adminUpdateSettingsUnderlyingReceivedInvocations: [SelectPlatformSettings] = []
    var adminUpdateSettingsReceivedInvocations: [SelectPlatformSettings] {
        get { adminUpdateSettingsReceivedInvocationsLock.withLock { adminUpdateSettingsUnderlyingReceivedInvocations } }
        set { adminUpdateSettingsReceivedInvocationsLock.withLock { adminUpdateSettingsUnderlyingReceivedInvocations = newValue } }
    }

    private let adminUpdateSettingsReturnValueLock = NSLock()
    private nonisolated(unsafe) var adminUpdateSettingsUnderlyingReturnValue: Result<SelectPlatformSettings, SelectAPIError>!
    var adminUpdateSettingsReturnValue: Result<SelectPlatformSettings, SelectAPIError>! {
        get { adminUpdateSettingsReturnValueLock.withLock { adminUpdateSettingsUnderlyingReturnValue } }
        set { adminUpdateSettingsReturnValueLock.withLock { adminUpdateSettingsUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var adminUpdateSettingsClosure: ((SelectPlatformSettings) async -> Result<SelectPlatformSettings, SelectAPIError>)?

    @concurrent func adminUpdateSettings(_ settings: SelectPlatformSettings) async -> Result<SelectPlatformSettings, SelectAPIError> {
        adminUpdateSettingsCallsCountLock.withLock { adminUpdateSettingsUnderlyingCallsCount += 1 }
        adminUpdateSettingsReceivedSettings = settings
        adminUpdateSettingsReceivedInvocationsLock.withLock { adminUpdateSettingsUnderlyingReceivedInvocations.append(settings) }
        if let adminUpdateSettingsClosure = adminUpdateSettingsClosure {
            return await adminUpdateSettingsClosure(settings)
        } else {
            return adminUpdateSettingsReturnValue
        }
    }
    //MARK: - adminCities

    private let adminCitiesCallsCountLock = NSLock()
    private nonisolated(unsafe) var adminCitiesUnderlyingCallsCount = 0
    var adminCitiesCallsCount: Int {
        get { adminCitiesCallsCountLock.withLock { adminCitiesUnderlyingCallsCount } }
        set { adminCitiesCallsCountLock.withLock { adminCitiesUnderlyingCallsCount = newValue } }
    }
    var adminCitiesCalled: Bool {
        return adminCitiesCallsCount > 0
    }

    private let adminCitiesReturnValueLock = NSLock()
    private nonisolated(unsafe) var adminCitiesUnderlyingReturnValue: Result<[SelectAdminCity], SelectAPIError>!
    var adminCitiesReturnValue: Result<[SelectAdminCity], SelectAPIError>! {
        get { adminCitiesReturnValueLock.withLock { adminCitiesUnderlyingReturnValue } }
        set { adminCitiesReturnValueLock.withLock { adminCitiesUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var adminCitiesClosure: (() async -> Result<[SelectAdminCity], SelectAPIError>)?

    @concurrent func adminCities() async -> Result<[SelectAdminCity], SelectAPIError> {
        adminCitiesCallsCountLock.withLock { adminCitiesUnderlyingCallsCount += 1 }
        if let adminCitiesClosure = adminCitiesClosure {
            return await adminCitiesClosure()
        } else {
            return adminCitiesReturnValue
        }
    }
    //MARK: - adminCreateCity

    private let adminCreateCityIdNameVisibleCallsCountLock = NSLock()
    private nonisolated(unsafe) var adminCreateCityIdNameVisibleUnderlyingCallsCount = 0
    var adminCreateCityIdNameVisibleCallsCount: Int {
        get { adminCreateCityIdNameVisibleCallsCountLock.withLock { adminCreateCityIdNameVisibleUnderlyingCallsCount } }
        set { adminCreateCityIdNameVisibleCallsCountLock.withLock { adminCreateCityIdNameVisibleUnderlyingCallsCount = newValue } }
    }
    var adminCreateCityIdNameVisibleCalled: Bool {
        return adminCreateCityIdNameVisibleCallsCount > 0
    }
    private let adminCreateCityIdNameVisibleReceivedArgumentsLock = NSLock()
    private nonisolated(unsafe) var adminCreateCityIdNameVisibleUnderlyingReceivedArguments: (id: String, name: String, visible: Bool)?
    var adminCreateCityIdNameVisibleReceivedArguments: (id: String, name: String, visible: Bool)? {
        get { adminCreateCityIdNameVisibleReceivedArgumentsLock.withLock { adminCreateCityIdNameVisibleUnderlyingReceivedArguments } }
        set { adminCreateCityIdNameVisibleReceivedArgumentsLock.withLock { adminCreateCityIdNameVisibleUnderlyingReceivedArguments = newValue } }
    }
    private let adminCreateCityIdNameVisibleReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var adminCreateCityIdNameVisibleUnderlyingReceivedInvocations: [(id: String, name: String, visible: Bool)] = []
    var adminCreateCityIdNameVisibleReceivedInvocations: [(id: String, name: String, visible: Bool)] {
        get { adminCreateCityIdNameVisibleReceivedInvocationsLock.withLock { adminCreateCityIdNameVisibleUnderlyingReceivedInvocations } }
        set { adminCreateCityIdNameVisibleReceivedInvocationsLock.withLock { adminCreateCityIdNameVisibleUnderlyingReceivedInvocations = newValue } }
    }

    private let adminCreateCityIdNameVisibleReturnValueLock = NSLock()
    private nonisolated(unsafe) var adminCreateCityIdNameVisibleUnderlyingReturnValue: Result<SelectAdminCity, SelectAPIError>!
    var adminCreateCityIdNameVisibleReturnValue: Result<SelectAdminCity, SelectAPIError>! {
        get { adminCreateCityIdNameVisibleReturnValueLock.withLock { adminCreateCityIdNameVisibleUnderlyingReturnValue } }
        set { adminCreateCityIdNameVisibleReturnValueLock.withLock { adminCreateCityIdNameVisibleUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var adminCreateCityIdNameVisibleClosure: ((String, String, Bool) async -> Result<SelectAdminCity, SelectAPIError>)?

    @concurrent func adminCreateCity(id: String, name: String, visible: Bool) async -> Result<SelectAdminCity, SelectAPIError> {
        adminCreateCityIdNameVisibleCallsCountLock.withLock { adminCreateCityIdNameVisibleUnderlyingCallsCount += 1 }
        adminCreateCityIdNameVisibleReceivedArguments = (id: id, name: name, visible: visible)
        adminCreateCityIdNameVisibleReceivedInvocationsLock.withLock { adminCreateCityIdNameVisibleUnderlyingReceivedInvocations.append((id: id, name: name, visible: visible)) }
        if let adminCreateCityIdNameVisibleClosure = adminCreateCityIdNameVisibleClosure {
            return await adminCreateCityIdNameVisibleClosure(id, name, visible)
        } else {
            return adminCreateCityIdNameVisibleReturnValue
        }
    }
    //MARK: - adminUpdateCity

    private let adminUpdateCityIdNameVisibleCallsCountLock = NSLock()
    private nonisolated(unsafe) var adminUpdateCityIdNameVisibleUnderlyingCallsCount = 0
    var adminUpdateCityIdNameVisibleCallsCount: Int {
        get { adminUpdateCityIdNameVisibleCallsCountLock.withLock { adminUpdateCityIdNameVisibleUnderlyingCallsCount } }
        set { adminUpdateCityIdNameVisibleCallsCountLock.withLock { adminUpdateCityIdNameVisibleUnderlyingCallsCount = newValue } }
    }
    var adminUpdateCityIdNameVisibleCalled: Bool {
        return adminUpdateCityIdNameVisibleCallsCount > 0
    }
    private let adminUpdateCityIdNameVisibleReceivedArgumentsLock = NSLock()
    private nonisolated(unsafe) var adminUpdateCityIdNameVisibleUnderlyingReceivedArguments: (id: String, name: String?, visible: Bool?)?
    var adminUpdateCityIdNameVisibleReceivedArguments: (id: String, name: String?, visible: Bool?)? {
        get { adminUpdateCityIdNameVisibleReceivedArgumentsLock.withLock { adminUpdateCityIdNameVisibleUnderlyingReceivedArguments } }
        set { adminUpdateCityIdNameVisibleReceivedArgumentsLock.withLock { adminUpdateCityIdNameVisibleUnderlyingReceivedArguments = newValue } }
    }
    private let adminUpdateCityIdNameVisibleReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var adminUpdateCityIdNameVisibleUnderlyingReceivedInvocations: [(id: String, name: String?, visible: Bool?)] = []
    var adminUpdateCityIdNameVisibleReceivedInvocations: [(id: String, name: String?, visible: Bool?)] {
        get { adminUpdateCityIdNameVisibleReceivedInvocationsLock.withLock { adminUpdateCityIdNameVisibleUnderlyingReceivedInvocations } }
        set { adminUpdateCityIdNameVisibleReceivedInvocationsLock.withLock { adminUpdateCityIdNameVisibleUnderlyingReceivedInvocations = newValue } }
    }

    private let adminUpdateCityIdNameVisibleReturnValueLock = NSLock()
    private nonisolated(unsafe) var adminUpdateCityIdNameVisibleUnderlyingReturnValue: Result<SelectAdminCity, SelectAPIError>!
    var adminUpdateCityIdNameVisibleReturnValue: Result<SelectAdminCity, SelectAPIError>! {
        get { adminUpdateCityIdNameVisibleReturnValueLock.withLock { adminUpdateCityIdNameVisibleUnderlyingReturnValue } }
        set { adminUpdateCityIdNameVisibleReturnValueLock.withLock { adminUpdateCityIdNameVisibleUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var adminUpdateCityIdNameVisibleClosure: ((String, String?, Bool?) async -> Result<SelectAdminCity, SelectAPIError>)?

    @concurrent func adminUpdateCity(id: String, name: String?, visible: Bool?) async -> Result<SelectAdminCity, SelectAPIError> {
        adminUpdateCityIdNameVisibleCallsCountLock.withLock { adminUpdateCityIdNameVisibleUnderlyingCallsCount += 1 }
        adminUpdateCityIdNameVisibleReceivedArguments = (id: id, name: name, visible: visible)
        adminUpdateCityIdNameVisibleReceivedInvocationsLock.withLock { adminUpdateCityIdNameVisibleUnderlyingReceivedInvocations.append((id: id, name: name, visible: visible)) }
        if let adminUpdateCityIdNameVisibleClosure = adminUpdateCityIdNameVisibleClosure {
            return await adminUpdateCityIdNameVisibleClosure(id, name, visible)
        } else {
            return adminUpdateCityIdNameVisibleReturnValue
        }
    }
    //MARK: - adminAssignGroupAdmin

    private let adminAssignGroupAdminGroupIDUserIDCallsCountLock = NSLock()
    private nonisolated(unsafe) var adminAssignGroupAdminGroupIDUserIDUnderlyingCallsCount = 0
    var adminAssignGroupAdminGroupIDUserIDCallsCount: Int {
        get { adminAssignGroupAdminGroupIDUserIDCallsCountLock.withLock { adminAssignGroupAdminGroupIDUserIDUnderlyingCallsCount } }
        set { adminAssignGroupAdminGroupIDUserIDCallsCountLock.withLock { adminAssignGroupAdminGroupIDUserIDUnderlyingCallsCount = newValue } }
    }
    var adminAssignGroupAdminGroupIDUserIDCalled: Bool {
        return adminAssignGroupAdminGroupIDUserIDCallsCount > 0
    }
    private let adminAssignGroupAdminGroupIDUserIDReceivedArgumentsLock = NSLock()
    private nonisolated(unsafe) var adminAssignGroupAdminGroupIDUserIDUnderlyingReceivedArguments: (groupID: String, userID: String)?
    var adminAssignGroupAdminGroupIDUserIDReceivedArguments: (groupID: String, userID: String)? {
        get { adminAssignGroupAdminGroupIDUserIDReceivedArgumentsLock.withLock { adminAssignGroupAdminGroupIDUserIDUnderlyingReceivedArguments } }
        set { adminAssignGroupAdminGroupIDUserIDReceivedArgumentsLock.withLock { adminAssignGroupAdminGroupIDUserIDUnderlyingReceivedArguments = newValue } }
    }
    private let adminAssignGroupAdminGroupIDUserIDReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var adminAssignGroupAdminGroupIDUserIDUnderlyingReceivedInvocations: [(groupID: String, userID: String)] = []
    var adminAssignGroupAdminGroupIDUserIDReceivedInvocations: [(groupID: String, userID: String)] {
        get { adminAssignGroupAdminGroupIDUserIDReceivedInvocationsLock.withLock { adminAssignGroupAdminGroupIDUserIDUnderlyingReceivedInvocations } }
        set { adminAssignGroupAdminGroupIDUserIDReceivedInvocationsLock.withLock { adminAssignGroupAdminGroupIDUserIDUnderlyingReceivedInvocations = newValue } }
    }

    private let adminAssignGroupAdminGroupIDUserIDReturnValueLock = NSLock()
    private nonisolated(unsafe) var adminAssignGroupAdminGroupIDUserIDUnderlyingReturnValue: Result<Void, SelectAPIError>!
    var adminAssignGroupAdminGroupIDUserIDReturnValue: Result<Void, SelectAPIError>! {
        get { adminAssignGroupAdminGroupIDUserIDReturnValueLock.withLock { adminAssignGroupAdminGroupIDUserIDUnderlyingReturnValue } }
        set { adminAssignGroupAdminGroupIDUserIDReturnValueLock.withLock { adminAssignGroupAdminGroupIDUserIDUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var adminAssignGroupAdminGroupIDUserIDClosure: ((String, String) async -> Result<Void, SelectAPIError>)?

    @concurrent func adminAssignGroupAdmin(groupID: String, userID: String) async -> Result<Void, SelectAPIError> {
        adminAssignGroupAdminGroupIDUserIDCallsCountLock.withLock { adminAssignGroupAdminGroupIDUserIDUnderlyingCallsCount += 1 }
        adminAssignGroupAdminGroupIDUserIDReceivedArguments = (groupID: groupID, userID: userID)
        adminAssignGroupAdminGroupIDUserIDReceivedInvocationsLock.withLock { adminAssignGroupAdminGroupIDUserIDUnderlyingReceivedInvocations.append((groupID: groupID, userID: userID)) }
        if let adminAssignGroupAdminGroupIDUserIDClosure = adminAssignGroupAdminGroupIDUserIDClosure {
            return await adminAssignGroupAdminGroupIDUserIDClosure(groupID, userID)
        } else {
            return adminAssignGroupAdminGroupIDUserIDReturnValue
        }
    }
    //MARK: - adminRemoveGroupMember

    private let adminRemoveGroupMemberGroupIDUserIDReasonCallsCountLock = NSLock()
    private nonisolated(unsafe) var adminRemoveGroupMemberGroupIDUserIDReasonUnderlyingCallsCount = 0
    var adminRemoveGroupMemberGroupIDUserIDReasonCallsCount: Int {
        get { adminRemoveGroupMemberGroupIDUserIDReasonCallsCountLock.withLock { adminRemoveGroupMemberGroupIDUserIDReasonUnderlyingCallsCount } }
        set { adminRemoveGroupMemberGroupIDUserIDReasonCallsCountLock.withLock { adminRemoveGroupMemberGroupIDUserIDReasonUnderlyingCallsCount = newValue } }
    }
    var adminRemoveGroupMemberGroupIDUserIDReasonCalled: Bool {
        return adminRemoveGroupMemberGroupIDUserIDReasonCallsCount > 0
    }
    private let adminRemoveGroupMemberGroupIDUserIDReasonReceivedArgumentsLock = NSLock()
    private nonisolated(unsafe) var adminRemoveGroupMemberGroupIDUserIDReasonUnderlyingReceivedArguments: (groupID: String, userID: String, reason: String)?
    var adminRemoveGroupMemberGroupIDUserIDReasonReceivedArguments: (groupID: String, userID: String, reason: String)? {
        get { adminRemoveGroupMemberGroupIDUserIDReasonReceivedArgumentsLock.withLock { adminRemoveGroupMemberGroupIDUserIDReasonUnderlyingReceivedArguments } }
        set { adminRemoveGroupMemberGroupIDUserIDReasonReceivedArgumentsLock.withLock { adminRemoveGroupMemberGroupIDUserIDReasonUnderlyingReceivedArguments = newValue } }
    }
    private let adminRemoveGroupMemberGroupIDUserIDReasonReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var adminRemoveGroupMemberGroupIDUserIDReasonUnderlyingReceivedInvocations: [(groupID: String, userID: String, reason: String)] = []
    var adminRemoveGroupMemberGroupIDUserIDReasonReceivedInvocations: [(groupID: String, userID: String, reason: String)] {
        get { adminRemoveGroupMemberGroupIDUserIDReasonReceivedInvocationsLock.withLock { adminRemoveGroupMemberGroupIDUserIDReasonUnderlyingReceivedInvocations } }
        set { adminRemoveGroupMemberGroupIDUserIDReasonReceivedInvocationsLock.withLock { adminRemoveGroupMemberGroupIDUserIDReasonUnderlyingReceivedInvocations = newValue } }
    }

    private let adminRemoveGroupMemberGroupIDUserIDReasonReturnValueLock = NSLock()
    private nonisolated(unsafe) var adminRemoveGroupMemberGroupIDUserIDReasonUnderlyingReturnValue: Result<Void, SelectAPIError>!
    var adminRemoveGroupMemberGroupIDUserIDReasonReturnValue: Result<Void, SelectAPIError>! {
        get { adminRemoveGroupMemberGroupIDUserIDReasonReturnValueLock.withLock { adminRemoveGroupMemberGroupIDUserIDReasonUnderlyingReturnValue } }
        set { adminRemoveGroupMemberGroupIDUserIDReasonReturnValueLock.withLock { adminRemoveGroupMemberGroupIDUserIDReasonUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var adminRemoveGroupMemberGroupIDUserIDReasonClosure: ((String, String, String) async -> Result<Void, SelectAPIError>)?

    @concurrent func adminRemoveGroupMember(groupID: String, userID: String, reason: String) async -> Result<Void, SelectAPIError> {
        adminRemoveGroupMemberGroupIDUserIDReasonCallsCountLock.withLock { adminRemoveGroupMemberGroupIDUserIDReasonUnderlyingCallsCount += 1 }
        adminRemoveGroupMemberGroupIDUserIDReasonReceivedArguments = (groupID: groupID, userID: userID, reason: reason)
        adminRemoveGroupMemberGroupIDUserIDReasonReceivedInvocationsLock.withLock { adminRemoveGroupMemberGroupIDUserIDReasonUnderlyingReceivedInvocations.append((groupID: groupID, userID: userID, reason: reason)) }
        if let adminRemoveGroupMemberGroupIDUserIDReasonClosure = adminRemoveGroupMemberGroupIDUserIDReasonClosure {
            return await adminRemoveGroupMemberGroupIDUserIDReasonClosure(groupID, userID, reason)
        } else {
            return adminRemoveGroupMemberGroupIDUserIDReasonReturnValue
        }
    }
    //MARK: - adminShutdownRoom

    private let adminShutdownRoomRoomIDReasonCallsCountLock = NSLock()
    private nonisolated(unsafe) var adminShutdownRoomRoomIDReasonUnderlyingCallsCount = 0
    var adminShutdownRoomRoomIDReasonCallsCount: Int {
        get { adminShutdownRoomRoomIDReasonCallsCountLock.withLock { adminShutdownRoomRoomIDReasonUnderlyingCallsCount } }
        set { adminShutdownRoomRoomIDReasonCallsCountLock.withLock { adminShutdownRoomRoomIDReasonUnderlyingCallsCount = newValue } }
    }
    var adminShutdownRoomRoomIDReasonCalled: Bool {
        return adminShutdownRoomRoomIDReasonCallsCount > 0
    }
    private let adminShutdownRoomRoomIDReasonReceivedArgumentsLock = NSLock()
    private nonisolated(unsafe) var adminShutdownRoomRoomIDReasonUnderlyingReceivedArguments: (roomID: String, reason: String)?
    var adminShutdownRoomRoomIDReasonReceivedArguments: (roomID: String, reason: String)? {
        get { adminShutdownRoomRoomIDReasonReceivedArgumentsLock.withLock { adminShutdownRoomRoomIDReasonUnderlyingReceivedArguments } }
        set { adminShutdownRoomRoomIDReasonReceivedArgumentsLock.withLock { adminShutdownRoomRoomIDReasonUnderlyingReceivedArguments = newValue } }
    }
    private let adminShutdownRoomRoomIDReasonReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var adminShutdownRoomRoomIDReasonUnderlyingReceivedInvocations: [(roomID: String, reason: String)] = []
    var adminShutdownRoomRoomIDReasonReceivedInvocations: [(roomID: String, reason: String)] {
        get { adminShutdownRoomRoomIDReasonReceivedInvocationsLock.withLock { adminShutdownRoomRoomIDReasonUnderlyingReceivedInvocations } }
        set { adminShutdownRoomRoomIDReasonReceivedInvocationsLock.withLock { adminShutdownRoomRoomIDReasonUnderlyingReceivedInvocations = newValue } }
    }

    private let adminShutdownRoomRoomIDReasonReturnValueLock = NSLock()
    private nonisolated(unsafe) var adminShutdownRoomRoomIDReasonUnderlyingReturnValue: Result<Void, SelectAPIError>!
    var adminShutdownRoomRoomIDReasonReturnValue: Result<Void, SelectAPIError>! {
        get { adminShutdownRoomRoomIDReasonReturnValueLock.withLock { adminShutdownRoomRoomIDReasonUnderlyingReturnValue } }
        set { adminShutdownRoomRoomIDReasonReturnValueLock.withLock { adminShutdownRoomRoomIDReasonUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var adminShutdownRoomRoomIDReasonClosure: ((String, String) async -> Result<Void, SelectAPIError>)?

    @concurrent func adminShutdownRoom(roomID: String, reason: String) async -> Result<Void, SelectAPIError> {
        adminShutdownRoomRoomIDReasonCallsCountLock.withLock { adminShutdownRoomRoomIDReasonUnderlyingCallsCount += 1 }
        adminShutdownRoomRoomIDReasonReceivedArguments = (roomID: roomID, reason: reason)
        adminShutdownRoomRoomIDReasonReceivedInvocationsLock.withLock { adminShutdownRoomRoomIDReasonUnderlyingReceivedInvocations.append((roomID: roomID, reason: reason)) }
        if let adminShutdownRoomRoomIDReasonClosure = adminShutdownRoomRoomIDReasonClosure {
            return await adminShutdownRoomRoomIDReasonClosure(roomID, reason)
        } else {
            return adminShutdownRoomRoomIDReasonReturnValue
        }
    }
}
nonisolated class SelectHTTPTransportMock: SelectHTTPTransportProtocol, @unchecked Sendable {

    //MARK: - response

    nonisolated(unsafe) var responseForThrowableError: Error?
    private let responseForCallsCountLock = NSLock()
    private nonisolated(unsafe) var responseForUnderlyingCallsCount = 0
    var responseForCallsCount: Int {
        get { responseForCallsCountLock.withLock { responseForUnderlyingCallsCount } }
        set { responseForCallsCountLock.withLock { responseForUnderlyingCallsCount = newValue } }
    }
    var responseForCalled: Bool {
        return responseForCallsCount > 0
    }
    private let responseForReceivedRequestLock = NSLock()
    private nonisolated(unsafe) var responseForUnderlyingReceivedRequest: URLRequest?
    var responseForReceivedRequest: URLRequest? {
        get { responseForReceivedRequestLock.withLock { responseForUnderlyingReceivedRequest } }
        set { responseForReceivedRequestLock.withLock { responseForUnderlyingReceivedRequest = newValue } }
    }
    private let responseForReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var responseForUnderlyingReceivedInvocations: [URLRequest] = []
    var responseForReceivedInvocations: [URLRequest] {
        get { responseForReceivedInvocationsLock.withLock { responseForUnderlyingReceivedInvocations } }
        set { responseForReceivedInvocationsLock.withLock { responseForUnderlyingReceivedInvocations = newValue } }
    }

    private let responseForReturnValueLock = NSLock()
    private nonisolated(unsafe) var responseForUnderlyingReturnValue: (Data, URLResponse)!
    var responseForReturnValue: (Data, URLResponse)! {
        get { responseForReturnValueLock.withLock { responseForUnderlyingReturnValue } }
        set { responseForReturnValueLock.withLock { responseForUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var responseForClosure: ((URLRequest) async throws -> (Data, URLResponse))?

    @concurrent func response(for request: URLRequest) async throws -> (Data, URLResponse) {
        if let error = responseForThrowableError {
            throw error
        }
        responseForCallsCountLock.withLock { responseForUnderlyingCallsCount += 1 }
        responseForReceivedRequest = request
        responseForReceivedInvocationsLock.withLock { responseForUnderlyingReceivedInvocations.append(request) }
        if let responseForClosure = responseForClosure {
            return try await responseForClosure(request)
        } else {
            return responseForReturnValue
        }
    }
}
nonisolated class SelectServiceDiscoveryMock: SelectServiceDiscoveryProtocol, @unchecked Sendable {

    //MARK: - backendBaseURL

    private let backendBaseURLCallsCountLock = NSLock()
    private nonisolated(unsafe) var backendBaseURLUnderlyingCallsCount = 0
    var backendBaseURLCallsCount: Int {
        get { backendBaseURLCallsCountLock.withLock { backendBaseURLUnderlyingCallsCount } }
        set { backendBaseURLCallsCountLock.withLock { backendBaseURLUnderlyingCallsCount = newValue } }
    }
    var backendBaseURLCalled: Bool {
        return backendBaseURLCallsCount > 0
    }

    private let backendBaseURLReturnValueLock = NSLock()
    private nonisolated(unsafe) var backendBaseURLUnderlyingReturnValue: Result<URL, SelectAPIError>!
    var backendBaseURLReturnValue: Result<URL, SelectAPIError>! {
        get { backendBaseURLReturnValueLock.withLock { backendBaseURLUnderlyingReturnValue } }
        set { backendBaseURLReturnValueLock.withLock { backendBaseURLUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var backendBaseURLClosure: (() async -> Result<URL, SelectAPIError>)?

    @concurrent func backendBaseURL() async -> Result<URL, SelectAPIError> {
        backendBaseURLCallsCountLock.withLock { backendBaseURLUnderlyingCallsCount += 1 }
        if let backendBaseURLClosure = backendBaseURLClosure {
            return await backendBaseURLClosure()
        } else {
            return backendBaseURLReturnValue
        }
    }
}
nonisolated class SelectSessionLoginServiceMock: SelectSessionLoginServiceProtocol, @unchecked Sendable {

    //MARK: - login

    private let loginJwtCallsCountLock = NSLock()
    private nonisolated(unsafe) var loginJwtUnderlyingCallsCount = 0
    var loginJwtCallsCount: Int {
        get { loginJwtCallsCountLock.withLock { loginJwtUnderlyingCallsCount } }
        set { loginJwtCallsCountLock.withLock { loginJwtUnderlyingCallsCount = newValue } }
    }
    var loginJwtCalled: Bool {
        return loginJwtCallsCount > 0
    }
    private let loginJwtReceivedJwtLock = NSLock()
    private nonisolated(unsafe) var loginJwtUnderlyingReceivedJwt: String?
    var loginJwtReceivedJwt: String? {
        get { loginJwtReceivedJwtLock.withLock { loginJwtUnderlyingReceivedJwt } }
        set { loginJwtReceivedJwtLock.withLock { loginJwtUnderlyingReceivedJwt = newValue } }
    }
    private let loginJwtReceivedInvocationsLock = NSLock()
    private nonisolated(unsafe) var loginJwtUnderlyingReceivedInvocations: [String] = []
    var loginJwtReceivedInvocations: [String] {
        get { loginJwtReceivedInvocationsLock.withLock { loginJwtUnderlyingReceivedInvocations } }
        set { loginJwtReceivedInvocationsLock.withLock { loginJwtUnderlyingReceivedInvocations = newValue } }
    }

    private let loginJwtReturnValueLock = NSLock()
    private nonisolated(unsafe) var loginJwtUnderlyingReturnValue: Result<UserSessionProtocol, AuthenticationServiceError>!
    var loginJwtReturnValue: Result<UserSessionProtocol, AuthenticationServiceError>! {
        get { loginJwtReturnValueLock.withLock { loginJwtUnderlyingReturnValue } }
        set { loginJwtReturnValueLock.withLock { loginJwtUnderlyingReturnValue = newValue } }
    }
    nonisolated(unsafe) var loginJwtClosure: ((String) async -> Result<UserSessionProtocol, AuthenticationServiceError>)?

    @concurrent func login(jwt: String) async -> Result<UserSessionProtocol, AuthenticationServiceError> {
        loginJwtCallsCountLock.withLock { loginJwtUnderlyingCallsCount += 1 }
        loginJwtReceivedJwt = jwt
        loginJwtReceivedInvocationsLock.withLock { loginJwtUnderlyingReceivedInvocations.append(jwt) }
        if let loginJwtClosure = loginJwtClosure {
            return await loginJwtClosure(jwt)
        } else {
            return loginJwtReturnValue
        }
    }
}
// swiftlint:enable all
