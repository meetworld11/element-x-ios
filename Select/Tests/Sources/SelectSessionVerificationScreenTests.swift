//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Testing

struct SelectSessionVerificationScreenTests {
    private let emojis = SessionVerificationControllerProxyMock.emojis
    
    @Test("The comparison with the user's other device has the Select texts until it ends")
    func compareDevices() {
        for state in [SessionVerificationScreenStateMachine.State.showingChallenge(emojis: emojis), .acceptingChallenge(emojis: emojis), .decliningChallenge(emojis: emojis)] {
            let viewState = makeViewState(flow: .deviceInitiator, verificationState: state)
            #expect(viewState.selectTitle == SL10n.screenSelectVerificationCompareTitle)
            #expect(viewState.selectMessage == SL10n.screenSelectVerificationCompareMessage)
        }
    }
    
    @Test("The comparison with another person doesn't mention the user's own device")
    func compareUsers() {
        let viewState = makeViewState(flow: .userInitiator(userID: "@bob:select.test"), verificationState: .showingChallenge(emojis: emojis))
        #expect(viewState.selectTitle == SL10n.screenSelectVerificationCompareTitle)
        #expect(viewState.selectMessage == viewState.message)
    }
    
    @Test("The other steps keep the upstream texts")
    func otherSteps() {
        for state in [SessionVerificationScreenStateMachine.State.initial, .verified, .cancelled] {
            let viewState = makeViewState(flow: .deviceInitiator, verificationState: state)
            #expect(viewState.selectTitle == viewState.title)
            #expect(viewState.selectMessage == viewState.message)
        }
    }
    
    // MARK: - Helpers
    
    private func makeViewState(flow: SessionVerificationScreenFlow,
                               verificationState: SessionVerificationScreenStateMachine.State) -> SessionVerificationScreenViewState {
        SessionVerificationScreenViewState(flow: flow, learnMoreURL: "https://select.test", ownProfile: .mockAlice, verificationState: verificationState)
    }
}
