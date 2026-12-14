//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Replaces upstream screen views with Select ones, keyed by the upstream view type.
struct SelectScreenViewHook: ScreenViewHookProtocol {
    typealias Replacement = @MainActor (_ original: any View) -> AnyView
    
    /// Replacement factories by `ObjectIdentifier` of the upstream view type.
    let replacements: [ObjectIdentifier: Replacement]
    
    init(runtime: SelectRuntime) {
        replacements = [
            ObjectIdentifier(HomeScreen.self): { original in
                AnyView(SelectHomeScreen(original: AnyView(original), runtime: runtime))
            }
        ]
    }
    
    func view(for original: any View) -> AnyView? {
        replacements[ObjectIdentifier(type(of: original))]?(original)
    }
}
