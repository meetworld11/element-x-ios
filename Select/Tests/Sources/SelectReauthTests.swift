//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
@testable import ElementX
import SwiftUI
import Testing

struct SelectReauthCodeScreenViewModelTests {
    private var apiClient: SelectAPIClientMock!
    private var viewModel: SelectReauthCodeScreenViewModel!
    
    private var context: SelectReauthCodeScreenViewModel.Context {
        viewModel.context
    }
    
    @Test("Opening the screen sends a fresh code and shows the number it went to")
    mutating func requestOnOpen() async throws {
        setupViewModel()
        
        try await deferFulfillment(context.observe(\.viewState.resendCountdown)) { $0 == 60 }.fulfill()
        #expect(apiClient.requestReauthCallsCount == 1)
        #expect(context.viewState.phoneDisplayString != nil)
        #expect(apiClient.profileUserIDReceivedUserID == "@alice:select.test")
    }
    
    @Test("A correct code hands out the reauth code")
    mutating func verify() async throws {
        setupViewModel()
        try await deferFulfillment(context.observe(\.viewState.resendCountdown)) { $0 == 60 }.fulfill()
        
        let deferred = deferFulfillment(viewModel.actionsPublisher) { _ in true }
        context.code = "000000"
        context.send(viewAction: .codeChanged)
        let action = try await deferred.fulfill()
        
        guard case .verified(let reauthCode) = action else { return }
        let expected = SelectContract.response(SelectReauthCode.self, of: .verifyReauth).reauthCode
        #expect(reauthCode == expected)
        #expect(apiClient.verifyReauthRequestIDCodeReceivedArguments?.code == "000000")
    }
    
    @Test("Without a code nothing is verified; a wrong code shows the error")
    mutating func wrongCode() async throws {
        setupViewModel()
        apiClient.verifyReauthRequestIDCodeReturnValue = .failure(.server(SelectAPIServerError(status: 400, code: .invalidCode)))
        try await deferFulfillment(context.observe(\.viewState.resendCountdown)) { $0 == 60 }.fulfill()
        
        context.code = "123"
        context.send(viewAction: .codeChanged)
        #expect(!apiClient.verifyReauthRequestIDCodeCalled)
        
        let deferred = deferFulfillment(context.observe(\.viewState.error)) { $0 == .invalidCode }
        context.code = "123456"
        context.send(viewAction: .codeChanged)
        try await deferred.fulfill()
    }
    
    @Test("A new code waits for the countdown")
    mutating func resend() async throws {
        setupViewModel()
        try await deferFulfillment(context.observe(\.viewState.resendCountdown)) { $0 == 60 }.fulfill()
        
        context.send(viewAction: .resend)
        #expect(apiClient.requestReauthCallsCount == 1)
        
        viewModel.state.resendCountdown = 0
        let deferred = deferFulfillment(context.observe(\.viewState.resendCountdown)) { $0 == 60 }
        context.send(viewAction: .resend)
        try await deferred.fulfill()
        #expect(apiClient.requestReauthCallsCount == 2)
    }
    
    // MARK: - Helpers
    
    private mutating func setupViewModel() {
        apiClient = SelectAPIClientMock(.existingUser)
        viewModel = SelectReauthCodeScreenViewModel(purpose: .resetKeys, apiClient: apiClient, userID: "@alice:select.test", tick: nil)
    }
}

struct SelectEncryptionResetPasswordScreenTests {
    @Test("The reauth code goes into the upstream password and submits the reset")
    func submit() async throws {
        let passwordPublisher = PassthroughSubject<String, Never>()
        let viewModel = EncryptionResetPasswordScreenViewModel(passwordPublisher: passwordPublisher)
        let deferred = deferFulfillment(passwordPublisher) { _ in true }
        
        SelectEncryptionResetPasswordScreen.submit("reauth-code", to: viewModel.context)
        
        #expect(try await deferred.fulfill() == "reauth-code")
    }
}

struct SelectPendingAvatarTests {
    @Test("A saved photo uploads at the next session and is then forgotten; a failed upload keeps it")
    func upload() async throws {
        let avatar = SelectPendingAvatar(fileURL: .temporaryDirectory.appending(path: UUID().uuidString))
        #expect(!avatar.isPending)
        try avatar.save(#require(UIImage(systemName: "person")?.withTintColor(.red).pngData()))
        #expect(avatar.isPending)
        
        let clientProxy = ClientProxyMock(.init())
        clientProxy.setUserAvatarMediaReturnValue = .failure(.sdkError(ClientProxyMockError.generic))
        let userSession = UserSessionMock(.init(clientProxy: clientProxy))
        await avatar.upload(using: userSession)
        #expect(avatar.isPending)
        
        clientProxy.setUserAvatarMediaReturnValue = .success(())
        await avatar.upload(using: userSession)
        #expect(clientProxy.setUserAvatarMediaCallsCount == 2)
        #expect(!avatar.isPending)
    }
}

struct SelectPhoneNumberTests {
    @Test("A backend number reads back as the country and the national part")
    func e164() {
        #expect(SelectPhoneNumber(e164: "+79161234567")?.displayString == "+7 916 123-45-67")
        #expect(SelectPhoneNumber(e164: "+971501234567")?.country.id == "AE")
        #expect(SelectPhoneNumber(e164: "79161234567") == nil)
        #expect(SelectPhoneNumber(e164: "+86123") == nil)
    }
}
