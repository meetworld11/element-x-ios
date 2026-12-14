//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Pilot replacement of the upstream `HomeScreen` (P1): the upstream screen with a Select session badge.
///
/// It proves the screen view hook and `SelectRuntime` end to end until the real Select home screen lands (P4.2).
struct SelectHomeScreen: View {
    let original: AnyView
    let runtime: SelectRuntime
    
    var body: some View {
        original
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if let userID = runtime.sessionContext?.userID {
                    sessionBadge(userID: userID)
                }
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
        SelectHomeScreen(original: AnyView(Color.select.bgScreen.ignoresSafeArea()), runtime: runtime)
            .previewDisplayName("Session")
        
        SelectHomeScreen(original: AnyView(Color.select.bgScreen.ignoresSafeArea()), runtime: SelectRuntime())
            .previewDisplayName("No session")
    }
}
