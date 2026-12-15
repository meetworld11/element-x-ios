//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Pilot replacement of the upstream `HomeScreen` (P1): the upstream screen with a Select session badge, behind
/// the mandatory recovery key gate (P4.1).
///
/// It proves the screen view hook and `SelectRuntime` end to end until the real Select home screen lands (P4.2).
struct SelectHomeScreen: View {
    let original: AnyView
    /// The upstream view model's context; `nil` in previews.
    let context: HomeScreenViewModel.Context?
    let runtime: SelectRuntime
    
    var body: some View {
        original
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if let userID = runtime.sessionContext?.userID {
                    sessionBadge(userID: userID)
                }
            }
            .selectRecoveryGate(runtime.sessionContext?.sessionSecurityState) { action in
                context?.send(viewAction: Self.viewAction(for: action))
            }
    }
    
    /// The upstream action behind a choice on the recovery key gate.
    static func viewAction(for action: SelectRecoveryGateAction) -> HomeScreenViewAction {
        switch action {
        case .setUpRecovery: .setupRecovery
        case .confirmRecoveryKey: .confirmRecoveryKey
        case .resetEncryption: .resetEncryption
        }
    }
    
    private func sessionBadge(userID: String) -> some View {
        Text("\(SL10n.screenSelectHomePlaceholderTitle) · \(userID)")
            .font(.select.captionEmphasis)
            .foregroundStyle(.select.textOnAccent)
            .padding(.horizontal, Spacing.s12)
            .padding(.vertical, Spacing.s4)
            .background(.select.accent, in: Capsule())
            .padding(.bottom, Spacing.s8)
            .accessibilityIdentifier(SelectA11yIdentifiers.homeSessionBadge)
    }
}

// MARK: - Previews

struct SelectHomeScreen_Previews: PreviewProvider, TestablePreview {
    static let runtime = {
        let runtime = SelectRuntime()
        runtime.startSession(SelectSessionContext(userID: "@alice:select.test", apiClient: SelectAPIClientMock(.existingUser)))
        return runtime
    }()
    
    static var previews: some View {
        SelectHomeScreen(original: AnyView(Color.select.bgScreen.ignoresSafeArea()), context: nil, runtime: runtime)
            .previewDisplayName("Session")
        
        SelectHomeScreen(original: AnyView(Color.select.bgScreen.ignoresSafeArea()), context: nil, runtime: SelectRuntime())
            .previewDisplayName("No session")
    }
}
