//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A coordinator for a screen without a view model, e.g. a static tab root.
final class SelectHostingCoordinator: CoordinatorProtocol {
    private let view: AnyView
    
    init(view: AnyView) {
        self.view = view
    }
    
    func toPresentable() -> AnyView {
        view
    }
}
