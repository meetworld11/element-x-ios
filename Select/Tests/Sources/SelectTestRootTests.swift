//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Foundation
import SwiftUI
import Testing

struct SelectTestRootTests {
    @Test
    func upstreamLaunchesKeepTheUpstreamRoot() {
        #expect(SelectTestRoot.resolve(environment: [:]) == nil)
        #expect(SelectTestRoot.resolve(environment: ["UI_TESTS_SCREEN": "rootFlow"]) == nil)
        #expect(SelectTestRoot.resolve(environment: ["ACCESSIBILITY_VIEW": "HomeScreen_Previews"]) == nil)
    }
    
    @Test
    func selectScenarioLaunchesTheSelectUIRoot() {
        #expect(SelectTestRoot.resolve(environment: ["UI_TESTS_SCREEN": "select:restoreSession"]) == .ui(.restoreSession))
    }
    
    @Test
    func selectPreviewLaunchesTheSelectAccessibilityRoot() {
        #expect(SelectTestRoot.resolve(environment: ["ACCESSIBILITY_VIEW": "SelectHomeScreen_Previews"]) == .accessibility(previewName: "SelectHomeScreen_Previews"))
    }
    
    @Test
    func appHooksWitnessBuildsTheSelectRoot() {
        // The Select root registers the screen hook and turns animations off for the whole process.
        defer { resetGlobalState() }
        let appDelegate = AppDelegate()
        
        let coordinator = AppHooks().makeTestsAppCoordinator(appDelegate: appDelegate,
                                                             environment: ["UI_TESTS_SCREEN": "select:restoreSession"])
        
        #expect(coordinator is SelectUITestsAppCoordinator)
        #expect(AppHooks().makeTestsAppCoordinator(appDelegate: appDelegate, environment: [:]) == nil)
    }
    
    @Test
    func protocolWitnessIsTheSelectOne() {
        defer { resetGlobalState() }
        setenv("UI_TESTS_SCREEN", "select:restoreSession", 1)
        defer { unsetenv("UI_TESTS_SCREEN") }
        let hooks: any TestsAppCoordinatorProviding = AppHooks()
        
        // Through the protocol: a drifted signature would silently use the upstream `nil` default.
        #expect(hooks.makeTestsAppCoordinator(appDelegate: AppDelegate()) is SelectUITestsAppCoordinator)
    }
    
    // MARK: - Helpers
    
    private func resetGlobalState() {
        ScreenViewHooks.reset()
        TimelineItemViewHooks.reset()
        SelectTheme.reset()
        UIView.setAnimationsEnabled(true)
    }
}
