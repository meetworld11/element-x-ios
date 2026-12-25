//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import SwiftUI
import SwiftUIIntrospect

extension View {
    /// Replaces the screen and hides the tab bar until the recovery key is set up and confirmed.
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
    /// Whether this gate hid the tab bar, so it only shows again what it hid: screens like a room hide it themselves.
    @State private var tabBarHider = TabBarHider()
    
    func body(content: Content) -> some View {
        gatedContent(content)
            .toolbarVisibility(state == .hidden ? .automatic : .hidden, for: .navigationBar)
            // The tab root sets the tab bar's visibility and wins over `.toolbar(_:for: .tabBar)` from here,
            // so the gate hides it on the tab bar controller itself (spike P4.1c).
            .introspect(.tabView, on: .supportedVersions, scope: .ancestor) { tabBarController in
                tabBarHider.update(tabBarController, isGated: state != .hidden)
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
    
    /// The gate instead of the screen, not over it: a covered screen would stay in the accessibility tree.
    @ViewBuilder
    private func gatedContent(_ content: Content) -> some View {
        if state == .hidden {
            content
        } else {
            SelectRecoveryGateView(state: state, perform: perform)
        }
    }
}

/// Hides the tab bar while gated and shows it again only if it hid it.
private final class TabBarHider {
    private var didHide = false
    
    func update(_ tabBarController: UITabBarController, isGated: Bool) {
        if isGated, !tabBarController.isTabBarHidden {
            tabBarController.setTabBarHidden(true, animated: false)
            didHide = true
        } else if !isGated, didHide {
            tabBarController.setTabBarHidden(false, animated: false)
            didHide = false
        }
    }
}

/// The gate itself (Figma «Ключ восстановления: обязательная настройка» 2041:32, «… нужно подтвердить» 2041:58).
struct SelectRecoveryGateView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let state: SelectRecoveryGateState
    let perform: (SelectRecoveryGateAction) -> Void
    
    var body: some View {
        content
            // The gate hides the navigation bar, but its title stays as low as in Figma, under the room for the bar.
            .safeAreaPadding(.top, dynamicTypeSize.isAccessibilitySize ? 0 : 52)
    }
    
    @ViewBuilder
    private var content: some View {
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
