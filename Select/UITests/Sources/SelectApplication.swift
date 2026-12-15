//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SnapshotTesting
import XCTest

/// Launches the app on a Select UI test scenario and compares screenshots with the references.
enum SelectApplication {
    static func launch(_ scenario: SelectUITestsScenario, environment: [String: String] = [:]) -> XCUIApplication {
        checkEnvironment()
        
        let app = XCUIApplication()
        app.launchEnvironment = environment.merging(["UI_TESTS_SCREEN": "select:\(scenario.rawValue)"]) { $1 }
        app.launch()
        return app
    }
    
    private static func checkEnvironment() {
        let requiredSimulator = "iPhone18,3" // iPhone 17
        let requiredOSVersion = (major: 27, minor: 2)
        
        let osVersion = ProcessInfo.processInfo.operatingSystemVersion
        guard osVersion.majorVersion == requiredOSVersion.major, osVersion.minorVersion == requiredOSVersion.minor else {
            fatalError("Switch to iOS \(requiredOSVersion.major).\(requiredOSVersion.minor) for these tests.")
        }
        
        let deviceModel = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"]
        guard deviceModel == requiredSimulator else {
            fatalError("Running on \(deviceModel ?? "an unknown device") but the Select UI tests need an iPhone 17 (\(requiredSimulator)).")
        }
    }
}

@MainActor
extension XCUIApplication {
    /// Compares a screenshot with its reference in `__Snapshots__`. A missing reference fails unless `RECORD_FAILURES=true`.
    func assertScreenshot(testName: String = #function, step: Int? = nil, delay: Duration = .seconds(0.5)) async throws {
        try await Task.sleep(for: delay)
        
        let recordMode: SnapshotTestingConfiguration.Record = ProcessInfo.processInfo.environment["RECORD_FAILURES"] == "true" ? .failed : .never
        var name = String(testName.dropLast(2))
        if let step {
            name += "-\(step)"
        }
        
        let image = screenshot().image
        let failure = withSnapshotTesting(record: recordMode) {
            verifySnapshot(of: image, as: .image(precision: 0.99, perceptualPrecision: 0.98, scale: nil), named: name, testName: "selectUITests")
        }
        
        if let failure {
            XCTFail(failure)
        }
    }
}

extension XCUIApplication {
    /// Back from a pushed screen: the Select back button in chats, the system one elsewhere.
    func goBack() {
        let selectBack = buttons["BackButton"].firstMatch
        if selectBack.exists {
            selectBack.tap()
        } else {
            navigationBars.buttons.element(boundBy: 0).tap()
        }
    }
}
