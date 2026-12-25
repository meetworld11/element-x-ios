//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Replaces the upstream `SessionVerificationScreen`.
///
/// The state machine stays upstream; the look and the texts for the user's own devices are Select's.
struct SelectSessionVerificationScreen: View {
    @ObservedObject var context: SessionVerificationScreenViewModel.Context
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    var body: some View {
        content
            .interactiveDismissDisabled()
            .navigationBarBackButtonHidden(context.viewState.verificationState == .verified)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    switch context.viewState.flow {
                    case .userInitiator, .userResponder:
                        Button(SL10n.actionSelectCancel) {
                            context.send(viewAction: .cancel)
                        }
                    default:
                        EmptyView()
                    }
                }
            }
    }
    
    @ViewBuilder
    private var content: some View {
        switch context.viewState.verificationState {
        case .showingChallenge(let emojis), .acceptingChallenge(let emojis), .decliningChallenge(let emojis):
            SelectTitledLayout(title: context.viewState.selectTitle,
                               message: context.viewState.selectMessage,
                               horizontalPadding: Spacing.s16,
                               topPadding: 0,
                               contentSpacing: Spacing.s20) {
                emojiPanel(emojis)
            } buttons: {
                buttons
            }
        case .cancelled:
            status(.warning, isFailure: true)
        case .verified:
            status(.checkCircle)
        default:
            switch context.viewState.flow {
            case .deviceInitiator, .deviceResponder: status(.deviceMobile)
            case .userInitiator, .userResponder: status(.shieldCheck)
            }
        }
    }
    
    private func status(_ icon: SelectIcon, isFailure: Bool = false) -> some View {
        SelectStatusLayout(icon: icon, tone: isFailure ? .danger : .accent, title: context.viewState.selectTitle, message: context.viewState.selectMessage) {
            EmptyView()
        } buttons: {
            buttons
        }
    }
    
    private func emojiPanel(_ emojis: [SessionVerificationEmoji]) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Spacing.s8), count: dynamicTypeSize.isAccessibilitySize ? 2 : 4), spacing: Spacing.s8) {
            // By position: the same emoji can come twice.
            ForEach(Array(emojis.enumerated()), id: \.offset) { _, emoji in
                let name = emoji.localizedDescription
                VStack(spacing: Spacing.s2) {
                    Text(emoji.symbol)
                        .font(.select.titleLarge)
                        .accessibilityHidden(true)
                    // A line per word at most: a long word shrinks, it doesn't break.
                    Text(name)
                        .font(.select.caption)
                        .foregroundStyle(.select.textSecondary)
                        .lineLimit(max(1, name.split(separator: " ").count))
                        .minimumScaleFactor(0.7)
                        .multilineTextAlignment(.center)
                }
                .padding(.vertical, Spacing.s6)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .accessibilityElement(children: .combine)
            }
        }
        .padding(Spacing.s12)
        .selectCard(fill: .select.bgGrouped)
    }
    
    @ViewBuilder
    private var buttons: some View {
        switch context.viewState.verificationState {
        case .initial, .acceptingVerificationRequest, .requestingVerification,
             .verificationRequestAccepted, .startingSasVerification, .sasVerificationStarted, .cancelling:
            Button(SL10n.actionSelectStartVerification) {
                switch context.viewState.flow {
                case .deviceInitiator, .userInitiator:
                    context.send(viewAction: .requestVerification)
                case .deviceResponder, .userResponder:
                    context.send(viewAction: .acceptVerificationRequest)
                }
            }
            .buttonStyle(.select(size: .medium, isLoading: context.viewState.isWaiting, fillsWidth: true))
            .disabled(context.viewState.isWaiting)
            if context.viewState.showIgnoreButton {
                Button(SL10n.actionSelectIgnore) {
                    context.send(viewAction: .ignoreVerificationRequest)
                }
                .buttonStyle(.select(.text, size: .medium, fillsWidth: true))
                .disabled(context.viewState.isWaiting)
            }
        case .showingChallenge, .acceptingChallenge, .decliningChallenge:
            Button(SL10n.actionSelectTheyMatch) {
                context.send(viewAction: .accept)
            }
            .buttonStyle(.select(size: .medium, isLoading: context.viewState.isWaiting, fillsWidth: true))
            .disabled(context.viewState.isWaiting)
            Button(SL10n.actionSelectTheyDontMatch) {
                context.send(viewAction: .decline)
            }
            .buttonStyle(.select(.dangerSecondary, size: .medium, fillsWidth: true))
            .disabled(context.viewState.isWaiting)
        case .cancelled:
            switch context.viewState.flow {
            case .deviceInitiator, .userInitiator:
                Button(SL10n.actionSelectRetry) {
                    context.send(viewAction: .restart)
                }
                .buttonStyle(.select(size: .medium, fillsWidth: true))
            case .deviceResponder, .userResponder:
                Button(SL10n.actionSelectDone) {
                    context.send(viewAction: .done)
                }
                .buttonStyle(.select(size: .medium, fillsWidth: true))
            }
        case .verified:
            Button(SL10n.actionSelectContinue) {
                context.send(viewAction: .done)
            }
            .buttonStyle(.select(size: .medium, fillsWidth: true))
        }
    }
}

extension SessionVerificationScreenViewState {
    /// Select's titles; upstream's before the user confirms another person or a request, and at the end.
    var selectTitle: String {
        switch verificationState {
        case .showingChallenge, .acceptingChallenge, .decliningChallenge:
            SL10n.screenSelectVerificationCompareTitle
        case .cancelled:
            SL10n.screenSelectVerificationFailedTitle
        case .verified:
            title ?? ""
        default:
            if case .deviceInitiator = flow {
                SL10n.screenSelectVerificationStartTitle
            } else {
                title ?? ""
            }
        }
    }
    
    /// Select's messages; upstream's about another person and a request.
    var selectMessage: String {
        switch (verificationState, flow) {
        case (.cancelled, _):
            SL10n.screenSelectVerificationFailedMessage
        case (_, .userInitiator), (_, .userResponder):
            message
        case (.showingChallenge, _), (.acceptingChallenge, _), (.decliningChallenge, _):
            SL10n.screenSelectVerificationCompareMessage
        case (.verified, _):
            SL10n.screenSelectVerificationVerifiedMessage
        case (_, .deviceInitiator):
            SL10n.screenSelectVerificationStartMessage
        default:
            message
        }
    }
}

// MARK: - Previews

struct SelectSessionVerificationScreen_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        screen(state: .initial)
            .previewDisplayName("Initial")
        screen(state: .showingChallenge(emojis: SessionVerificationControllerProxyMock.emojis))
            .previewDisplayName("Challenge")
        screen(state: .verified)
            .previewDisplayName("Verified")
        screen(state: .cancelled)
            .previewDisplayName("Cancelled")
    }
    
    static func screen(state: SessionVerificationScreenStateMachine.State) -> some View {
        let viewModel = SessionVerificationScreenViewModel(sessionVerificationControllerProxy: SessionVerificationControllerProxyMock.configureMock(),
                                                           flow: .deviceInitiator,
                                                           userSession: UserSessionMock(.init()),
                                                           verificationState: state)
        return NavigationStack {
            SelectSessionVerificationScreen(context: viewModel.context)
        }
    }
}
