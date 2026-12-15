//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import SwiftUI
import SwiftUIIntrospect

extension View {
    /// Covers the screen and hides the tab bar until the recovery key is set up and confirmed.
    ///
    /// Used by every replaced screen a route can reach without the home screen (push, deep link).
    func selectRecoveryGate(_ securityState: CurrentValuePublisher<SessionSecurityState, Never>?,
                            perform: @escaping (SelectRecoveryGateAction) -> Void) -> some View {
        modifier(SelectRecoveryGateModifier(securityState: securityState, perform: perform))
    }
}

private struct SelectRecoveryGateModifier: ViewModifier {
    let securityState: CurrentValuePublisher<SessionSecurityState, Never>?
    let perform: (SelectRecoveryGateAction) -> Void
    @State private var state = SelectRecoveryGateState.hidden
    
    func body(content: Content) -> some View {
        content
            .overlay {
                if state != .hidden {
                    SelectRecoveryGateView(state: state, perform: perform)
                        .accessibilityAddTraits(.isModal)
                }
            }
            .toolbar(state == .hidden ? .automatic : .hidden, for: .navigationBar)
            // The tab root sets the tab bar's visibility and wins over `.toolbar(_:for: .tabBar)` from here,
            // so the gate hides it on the tab bar controller itself (spike P4.1c).
            .introspect(.tabView, on: .supportedVersions, scope: .ancestor) { tabBarController in
                let isGated = state != .hidden
                if tabBarController.isTabBarHidden != isGated {
                    tabBarController.setTabBarHidden(isGated, animated: false)
                }
            }
            .onReceive(securityState?.receive(on: DispatchQueue.main).eraseToAnyPublisher() ?? Empty().eraseToAnyPublisher()) { newValue in
                state = SelectRecoveryGateState(newValue)
            }
            .onAppear {
                if let securityState {
                    state = SelectRecoveryGateState(securityState.value)
                }
            }
    }
}

/// The gate itself (Figma «Ключ восстановления: обязательная настройка» 2041:32, «… нужно подтвердить» 2041:58).
struct SelectRecoveryGateView: View {
    let state: SelectRecoveryGateState
    let perform: (SelectRecoveryGateAction) -> Void
    
    var body: some View {
        switch state {
        case .hidden:
            EmptyView()
        case .setUp:
            SelectTitledLayout(title: SL10n.screenSelectRecoveryGateSetUpTitle, message: SL10n.screenSelectRecoveryGateSetUpMessage) {
                SelectOptionCard(icon: .key,
                                 title: SL10n.screenSelectRecoveryGateCreateKey,
                                 subtitle: SL10n.screenSelectRecoveryGateCreateKeySubtitle) {
                    perform(.setUpRecovery)
                }
                .accessibilityIdentifier(SelectA11yIdentifiers.recoveryGateSetUp)
            } buttons: {
                EmptyView()
            }
        case .confirm:
            SelectTitledLayout(title: SL10n.screenSelectRecoveryGateConfirmTitle, message: SL10n.screenSelectRecoveryGateConfirmMessage) {
                VStack(spacing: Spacing.s12) {
                    SelectOptionCard(icon: .key,
                                     title: SL10n.screenSelectIdentityConfirmationRecoveryKey,
                                     subtitle: SL10n.screenSelectRecoveryGateEnterKeySubtitle) {
                        perform(.confirmRecoveryKey)
                    }
                    .accessibilityIdentifier(SelectA11yIdentifiers.recoveryGateConfirm)
                    SelectOptionCard(icon: .whatsappLogo, title: SL10n.screenSelectRecoveryGateReset) {
                        perform(.resetEncryption)
                    }
                    .accessibilityIdentifier(SelectA11yIdentifiers.recoveryGateReset)
                }
            } buttons: {
                EmptyView()
            }
        }
    }
}

// MARK: - Previews

struct SelectRecoveryGateView_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        SelectRecoveryGateView(state: .setUp) { _ in }
            .previewDisplayName("Set up")
        SelectRecoveryGateView(state: .confirm) { _ in }
            .previewDisplayName("Confirm")
    }
}
