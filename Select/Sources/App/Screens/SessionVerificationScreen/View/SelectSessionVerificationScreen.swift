//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Replaces the upstream `SessionVerificationScreen` (Figma «Сверка кода безопасности», 1:2402).
///
/// Titles, messages and the state machine stay upstream; only the look is Select's.
struct SelectSessionVerificationScreen: View {
    @ObservedObject var context: SessionVerificationScreenViewModel.Context
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    var body: some View {
        SelectTitledLayout(title: context.viewState.title ?? "", message: context.viewState.message) {
            mainContent
        } buttons: {
            buttons
        }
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
    private var mainContent: some View {
        switch context.viewState.verificationState {
        case .showingChallenge(let emojis), .acceptingChallenge(let emojis), .decliningChallenge(let emojis):
            emojiPanel(emojis)
        case .verified:
            Label {
                Text(SL10n.screenSelectVerificationVerified)
            } icon: {
                SelectIconView(.checkCircle, size: 20)
                    .foregroundStyle(.select.accent)
            }
            .font(.select.bodyEmphasis)
            .foregroundStyle(.select.textPrimary)
            .padding(Spacing.s16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.select.bgCard, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .strokeBorder(Color.select.borderDivider, lineWidth: 1)
            }
        default:
            EmptyView()
        }
    }
    
    private func emojiPanel(_ emojis: [SessionVerificationEmoji]) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Spacing.s8), count: dynamicTypeSize.isAccessibilitySize ? 2 : 4), spacing: Spacing.s8) {
            // By position: the same emoji can come twice.
            ForEach(Array(emojis.enumerated()), id: \.offset) { _, emoji in
                VStack(spacing: Spacing.s4) {
                    Text(emoji.symbol)
                        .font(.select.titleLarge)
                        .accessibilityHidden(true)
                    Text(emoji.localizedDescription.capitalized)
                        .font(.select.caption)
                        .foregroundStyle(.select.textSecondary)
                        .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                        .minimumScaleFactor(0.7)
                        .multilineTextAlignment(dynamicTypeSize.isAccessibilitySize ? .center : .leading)
                }
                .padding(.vertical, Spacing.s8)
                .frame(maxWidth: .infinity)
                .background(.select.bgSecondary, in: RoundedRectangle(cornerRadius: Radius.button, style: .continuous))
                .accessibilityElement(children: .combine)
            }
        }
        .padding(Spacing.s12)
        .background(.select.bgCard, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .strokeBorder(Color.select.borderDivider, lineWidth: 1)
        }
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
            .buttonStyle(.select(isLoading: context.viewState.isWaiting, fillsWidth: true))
            .disabled(context.viewState.isWaiting)
            if context.viewState.showIgnoreButton {
                Button(SL10n.actionSelectIgnore) {
                    context.send(viewAction: .ignoreVerificationRequest)
                }
                .buttonStyle(.select(.text, fillsWidth: true))
                .disabled(context.viewState.isWaiting)
            }
        case .showingChallenge, .acceptingChallenge, .decliningChallenge:
            Button(SL10n.actionSelectTheyMatch) {
                context.send(viewAction: .accept)
            }
            .buttonStyle(.select(isLoading: context.viewState.isWaiting, fillsWidth: true))
            .disabled(context.viewState.isWaiting)
            Button(SL10n.actionSelectTheyDontMatch) {
                context.send(viewAction: .decline)
            }
            .buttonStyle(.select(.secondary, fillsWidth: true))
            .disabled(context.viewState.isWaiting)
        case .cancelled:
            switch context.viewState.flow {
            case .deviceInitiator, .userInitiator:
                Button(SL10n.actionSelectRetry) {
                    context.send(viewAction: .restart)
                }
                .buttonStyle(.select(fillsWidth: true))
            case .deviceResponder, .userResponder:
                Button(SL10n.actionSelectDone) {
                    context.send(viewAction: .done)
                }
                .buttonStyle(.select(fillsWidth: true))
            }
        case .verified:
            Button(SL10n.actionSelectContinue) {
                context.send(viewAction: .done)
            }
            .buttonStyle(.select(fillsWidth: true))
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
