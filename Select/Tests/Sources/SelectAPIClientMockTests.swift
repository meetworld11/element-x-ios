//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Foundation
import Testing

struct SelectAPIClientMockTests {
    @Test
    func everyCallAnswersWithAContractExample() async throws {
        let client = SelectAPIClientMock(.existingUser)
        
        #expect(try await client.requestOTP(phone: "+447700900123").get() == SelectOTPChallenge(requestID: "5b0f8a52-1f3e-4a8e-9a39-2a7c3c1d9e10", resendAfter: 60))
        #expect(try await client.otpStatus(requestID: "r").get() == .delivered)
        #expect(try await client.cities().get().map(\.id) == ["moscow", "dubai"])
        #expect(try await client.group(id: "g").get().myStatus == .none)
        #expect(try await client.myGroups().get().isEmpty)
        #expect(try await client.adminUser(id: "u").get().status == .blocked)
        #expect(await (try? client.deleteMe(reauthCode: "c").get()) != nil)
    }
    
    @Test
    func existingUserSignsIn() async throws {
        let verification = try await SelectAPIClientMock(.existingUser).verifyOTP(requestID: "r", code: "000000").get()
        
        #expect(verification == .login(SelectLoginToken(jwt: "eyJhbGciOiJSUzI1NiJ9.eyJzdWIiOiJ1In0.c2ln", expiresIn: 60)))
    }
    
    @Test
    func newUserRegisters() async throws {
        let verification = try await SelectAPIClientMock(.newUser).verifyOTP(requestID: "r", code: "000000").get()
        
        guard case .registration(let token) = verification else {
            Issue.record("Expected registration, got \(verification)")
            return
        }
        #expect(token.registrationToken == "rt_9W1cQ0b6m3Jx2fYkzS7dLp4vNh8aE5uT")
    }
    
    @Test
    func otpRateLimitedCarriesRetryAfter() async {
        let result = await SelectAPIClientMock(.otpRateLimited).requestOTP(phone: "+447700900123")
        
        #expect(result == .failure(.server(SelectAPIServerError(status: 429, code: .rateLimited, retryAfter: 900))))
    }
    
    @Test
    func notOnWhatsAppReportsTheStatus() async {
        #expect(await SelectAPIClientMock(.notOnWhatsApp).otpStatus(requestID: "r") == .success(.notOnWhatsApp))
    }
    
    @Test
    func blockedAccountFailsSignInAndSessionCalls() async {
        let client = SelectAPIClientMock(.blocked)
        let blocked = SelectAPIError.server(SelectAPIServerError(status: 403, code: .accountBlocked))
        
        #expect(await client.verifyOTP(requestID: "r", code: "000000") == .failure(blocked))
        #expect(await client.profile(userID: "@anna:select.test") == .failure(blocked))
        #expect(await client.myCities() == .failure(blocked))
    }
    
    @Test
    func rejoinCooldownHasTheTimeAndReason() async throws {
        let group = try await SelectAPIClientMock(.rejoinCooldown).group(id: "g").get()
        
        #expect(group.myStatus == .rejected)
        #expect(group.reason == "Заполните профиль")
        #expect(group.rejoinAllowedAt == Date(timeIntervalSince1970: 1_797_328_800))
    }
    
    @Test
    func mockFactoryHandsOutTheSameClient() {
        let client = SelectAPIClientMock(.existingUser)
        let factory = SelectAPIClientFactory.mock(client)
        
        #expect(factory.makeClient(nil) as? SelectAPIClientMock === client)
        #expect(factory.makeClient("@anna:select.test") as? SelectAPIClientMock === client)
    }
}
