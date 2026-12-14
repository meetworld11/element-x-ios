//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// Which Select test root, if any, the launch environment asks for.
enum SelectTestRoot: Equatable {
    case ui(SelectUITestsScenario)
    case accessibility(previewName: String)
    
    /// `UI_TESTS_SCREEN` values with this prefix belong to Select; upstream identifiers never use it.
    static let scenarioPrefix = "select:"
    
    static func resolve(environment: [String: String]) -> SelectTestRoot? {
        if let screen = environment["UI_TESTS_SCREEN"], screen.hasPrefix(scenarioPrefix) {
            let name = String(screen.dropFirst(scenarioPrefix.count))
            guard let scenario = SelectUITestsScenario(rawValue: name) else {
                fatalError("Unknown Select UI test scenario \(name)")
            }
            return .ui(scenario)
        }
        
        if let previewName = environment["ACCESSIBILITY_VIEW"], SelectTestablePreviewsDictionary.dictionary[previewName] != nil {
            return .accessibility(previewName: previewName)
        }
        
        return nil
    }
}
