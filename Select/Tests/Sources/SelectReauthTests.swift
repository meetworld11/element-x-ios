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
    
    @Test("Showing the screen, not creating its model, sends one code and shows the number it went to")
    mutating func appearance() async throws {
        setupViewModel()
        let screen = context
        await expectNoCodeRequest { }
        #expect(!apiClient.profileUserIDCalled)
        
        try await appear()
        #expect(apiClient.requestReauthCallsCount == 1)
        #expect(context.viewState.phoneDisplayString != nil)
        #expect(apiClient.profileUserIDReceivedUserID == "@alice:select.test")
        
        // The view can appear again.
        viewModel.state.resendCountdown = 0
        await expectNoCodeRequest { screen.send(viewAction: .appeared) }
    }
    
    @Test("A correct code hands out the reauth code")
    mutating func verify() async throws {
        setupViewModel()
        try await appear()
        
        let deferred = deferFulfillment(viewModel.actionsPublisher) { _ in true }
        context.code = "000000"
        context.send(viewAction: .codeChanged)
        let action = try await deferred.fulfill()
        
        let reauthCode = switch action {
        case .verified(let reauthCode): reauthCode
        }
        let expected = SelectContract.response(SelectReauthCode.self, of: .verifyReauth).reauthCode
        #expect(reauthCode == expected)
        #expect(apiClient.verifyReauthRequestIDCodeReceivedArguments?.code == "000000")
    }
    
    @Test("Without a code nothing is verified; a wrong code shows the error")
    mutating func wrongCode() async throws {
        setupViewModel()
        apiClient.verifyReauthRequestIDCodeReturnValue = .failure(.server(SelectAPIServerError(status: 400, code: .invalidCode)))
        try await appear()
        
        let screen = context
        let client = try #require(apiClient)
        await waitForConfirmation(expectedCount: 0, timeout: .seconds(1)) { confirmation in
            client.verifyReauthRequestIDCodeClosure = { _, _ in
                confirmation()
                return .failure(.network)
            }
            screen.code = "123"
            screen.send(viewAction: .codeChanged)
        }
        client.verifyReauthRequestIDCodeClosure = nil
        
        let deferred = deferFulfillment(context.observe(\.viewState.error)) { $0 == .invalidCode }
        context.code = "123456"
        context.send(viewAction: .codeChanged)
        try await deferred.fulfill()
    }
    
    @Test("Every failure of the check is shown",
          arguments: [(.server(SelectAPIServerError(status: 400, code: .codeExpired)), .codeExpired),
                      (.server(SelectAPIServerError(status: 429, code: .rateLimited, retryAfter: 900)), .rateLimited(minutes: 15)),
                      (.serverUnavailable, nil)] as [(SelectAPIError, SelectOTPScreenError?)])
    mutating func verifyFailure(error: SelectAPIError, expected: SelectOTPScreenError?) async throws {
        setupViewModel()
        apiClient.verifyReauthRequestIDCodeReturnValue = .failure(error)
        try await appear()
        
        let deferred = deferFulfillment(context.observe(\.viewState)) { $0.error != nil || $0.bindings.alertInfo != nil }
        context.code = "123456"
        context.send(viewAction: .codeChanged)
        try await deferred.fulfill()
        #expect(context.viewState.error == expected)
        #expect((context.alertInfo?.id == .serverUnavailable) == (expected == nil))
    }
    
    @Test("While the first code is on its way another one can't be requested")
    mutating func resendBeforeFirstCode() async throws {
        setupViewModel()
        let screen = context
        let client = try #require(apiClient)
        // The number is still loading.
        await waitForConfirmation(expectedCount: 1) { confirmation in
            client.profileUserIDClosure = { _ in
                confirmation()
                return await withUnsafeContinuation { _ in }
            }
            screen.send(viewAction: .appeared)
        }
        #expect(screen.viewState.resendCountdown == 0)
        
        await expectNoCodeRequest { screen.send(viewAction: .resend) }
    }
    
    @Test("A new code waits for the countdown")
    mutating func resend() async throws {
        setupViewModel()
        try await appear()
        
        let screen = context
        await expectNoCodeRequest { screen.send(viewAction: .resend) }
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
    
    /// Shows the screen and waits for its first code.
    private func appear() async throws {
        let deferred = deferFulfillment(context.observe(\.viewState.resendCountdown)) { $0 == 60 }
        context.send(viewAction: .appeared)
        try await deferred.fulfill()
    }
    
    private func expectNoCodeRequest(_ action: @escaping () -> Void) async {
        let client = apiClient!
        await waitForConfirmation(expectedCount: 0, timeout: .seconds(1)) { confirmation in
            client.requestReauthClosure = {
                confirmation()
                return .failure(.network)
            }
            action()
        }
        client.requestReauthClosure = nil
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
    
    @Test("An upload that outlives its session keeps the photo the next user picked")
    func uploadAfterSignOut() async throws {
        let avatar = SelectPendingAvatar(fileURL: .temporaryDirectory.appending(path: UUID().uuidString))
        defer { avatar.forget() }
        let photo = try #require(UIImage(systemName: "person")?.withTintColor(.red).pngData())
        avatar.save(photo)
        
        let clientProxy = ClientProxyMock(.init())
        let runtime = SelectRuntime()
        let hook = SelectRootFlowHook(runtime: runtime, apiClientFactory: .mock(SelectAPIClientMock(.existingUser)), pendingAvatar: avatar)
        clientProxy.setUserAvatarMediaClosure = { _ in
            hook.configure(for: .authentication)
            #expect(!avatar.isPending)
            avatar.save(photo)
            return .success(())
        }
        
        await withCheckedContinuation { continuation in
            runtime.runInSession {
                await avatar.upload(using: UserSessionMock(.init(clientProxy: clientProxy)))
                continuation.resume()
            }
        }
        #expect(clientProxy.setUserAvatarMediaCallsCount == 1)
        #expect(avatar.isPending)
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
    
    @Test("Digits of any script become 0–9, everything else is dropped",
          arguments: [("٩١٦", "916"), ("۴۵۶", "456"), ("+7 (916) a1", "79161"), ("万½", ""), ("", "")])
    func asciiDigits(text: String, expected: String) {
        #expect(text.selectASCIIDigits == expected)
    }
    
    @Test("A number typed with Arabic digits goes to the backend in 0–9")
    func arabicDigits() {
        #expect(SelectPhoneNumber(country: .russia, nationalNumber: "٩١٦١٢٣٤٥٦٧").e164 == "+79161234567")
        #expect(SelectPhoneNumber.format("٩١٦١٢٣٤٥٦٧", country: .russia) == "916 123-45-67")
    }
}
