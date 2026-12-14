//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// The witness for `TestsAppCoordinatorProviding`: launches a Select test root when the environment asks for one.
@MainActor
extension AppHooks {
    func makeTestsAppCoordinator(appDelegate: AppDelegate) -> AppCoordinatorProtocol? {
        makeTestsAppCoordinator(appDelegate: appDelegate, environment: ProcessInfo.processInfo.environment)
    }
    
    func makeTestsAppCoordinator(appDelegate: AppDelegate, environment: [String: String]) -> AppCoordinatorProtocol? {
        #if DEBUG
        switch SelectTestRoot.resolve(environment: environment) {
        case .ui(let scenario):
            return SelectUITestsAppCoordinator(scenario: scenario, appDelegate: appDelegate)
        case .accessibility(let previewName):
            return SelectAccessibilityTestsAppCoordinator(previewName: previewName, appDelegate: appDelegate)
        case nil:
            return nil
        }
        #else
        return nil
        #endif
    }
}
