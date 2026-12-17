//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Replaces the upstream `SessionVerificationScreen` (Figma «Сверка кода безопасности», 1:2402).
///
/// The state machine and most texts stay upstream; the look and the texts of the comparison are Select's.
struct SelectSessionVerificationScreen: View {
    @ObservedObject var context: SessionVerificationScreenViewModel.Context
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    var body: some View {
        SelectTitledLayout(title: context.viewState.selectTitle,
                           message: context.viewState.selectMessage,
                           topPadding: 0) {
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
            HStack(spacing: Spacing.s12) {
                SelectIconView(.checkCircle)
                    .foregroundStyle(.select.accent)
                Text(SL10n.screenSelectVerificationVerified)
                    .font(.select.bodyEmphasis)
                    .foregroundStyle(.select.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s12)
            .frame(minHeight: 52)
            .selectCard()
        default:
            EmptyView()
        }
    }
    
    private func emojiPanel(_ emojis: [SessionVerificationEmoji]) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Spacing.s12), count: dynamicTypeSize.isAccessibilitySize ? 2 : 4), spacing: Spacing.s12) {
            // By position: the same emoji can come twice.
            ForEach(Array(emojis.enumerated()), id: \.offset) { _, emoji in
                let name = emoji.localizedDescription.capitalized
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
                .padding(.horizontal, Spacing.s4)
                .padding(.vertical, Spacing.s6)
                .frame(maxWidth: .infinity, minHeight: 73, maxHeight: .infinity)
                .background(.select.bgSecondary, in: RoundedRectangle(cornerRadius: Radius.button, style: .continuous))
                .accessibilityElement(children: .combine)
            }
        }
        .padding(Spacing.s16)
        .selectCard()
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
            .buttonStyle(.select(.secondary, size: .medium, fillsWidth: true))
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
    /// The upstream title, but Select's while the emojis are compared (Figma 1:2402).
    var selectTitle: String {
        isComparing ? SL10n.screenSelectVerificationCompareTitle : title ?? ""
    }
    
    /// The upstream message, but Select's while the user compares the emojis with their own other device.
    var selectMessage: String {
        switch flow {
        case .deviceInitiator, .deviceResponder:
            isComparing ? SL10n.screenSelectVerificationCompareMessage : message
        case .userInitiator, .userResponder:
            message
        }
    }
    
    private var isComparing: Bool {
        switch verificationState {
        case .showingChallenge, .acceptingChallenge, .decliningChallenge: true
        default: false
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
