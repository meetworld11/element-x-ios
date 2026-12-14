//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Yams

/// `Select/Tests/test-matrix.yml`: the tests each Select screen has (AC-T4).
public struct TestMatrix: Decodable, Sendable {
    public struct Scenario: Decodable, Sendable {
        public let name: String
        public let phase: String
    }
    
    /// A list of names, or `n/a` with the reason there is none.
    public enum Entries: Decodable, Equatable, Sendable {
        case names([String])
        case notApplicable(reason: String)
        
        public init(from decoder: Decoder) throws {
            let container = try decoder.singleValueContainer()
            if let names = try? container.decode([String].self) {
                self = .names(names)
                return
            }
            let text = try container.decode(String.self)
            guard text.hasPrefix("n/a") else {
                throw DecodingError.dataCorruptedError(in: container, debugDescription: "Expected a list or \"n/a: <reason>\", got \"\(text)\"")
            }
            let reason = text.dropFirst(3).drop { $0 == ":" || $0 == " " }
            self = .notApplicable(reason: String(reason))
        }
        
        var names: [String] {
            if case .names(let names) = self {
                names
            } else {
                []
            }
        }
    }
    
    public struct Screen: Decodable, Sendable {
        public let id: String
        public let unit: Entries
        public let previews: Entries
        public let ui: Entries
    }
    
    public let requiredReplacedViews: Int
    public let closedPhases: [String]
    public let requiredScenarios: [Scenario]
    public let screens: [Screen]
    
    enum CodingKeys: String, CodingKey {
        case requiredReplacedViews = "required_replaced_views"
        case closedPhases = "closed_phases"
        case requiredScenarios = "required_scenarios"
        case screens
    }
}

/// Checks the test matrix against the code (AC-T4); all paths are relative to the repository root.
public struct TestMatrixChecker {
    public static let matrixPath = "Select/Tests/test-matrix.yml"
    public static let replacedViewsPath = "Select/replaced-views.yml"
    public static let screensDirectory = "Select/Sources/App/Screens"
    public static let unitTestsDirectory = "Select/Tests/Sources"
    public static let generatedPreviewTestsPath = "Select/PreviewTests/Sources/GeneratedSelectPreviewTests.swift"
    public static let scenariosPath = "Select/Sources/App/Testing/SelectUITestsScenario.swift"
    public static let uiTestsDirectory = "Select/UITests/Sources"
    
    private let root: URL
    
    public init(root: URL) {
        self.root = root
    }
    
    /// Problems found; empty means the matrix holds. `strict` checks every required scenario and the screen count.
    public func check(strict: Bool) throws -> [String] {
        let matrix = try YAMLDecoder().decode(TestMatrix.self, from: read(Self.matrixPath))
        let replacedViews = try ReplacedViews.load(from: root.appending(path: Self.replacedViewsPath))
        
        var problems: [String] = []
        let rows = Dictionary(matrix.screens.map { ($0.id, $0) }) { first, _ in first }
        for id in Set(matrix.screens.map(\.id)) where matrix.screens.count(where: { $0.id == id }) > 1 {
            problems.append("\(id): несколько строк в test-matrix.yml")
        }
        
        for id in try requiredScreenIDs(replacedViews: replacedViews) where rows[id] == nil {
            problems.append("\(id): нет строки в test-matrix.yml")
        }
        
        let suites = try declaredTypes(in: Self.unitTestsDirectory)
        let generatedPreviewTests = try read(Self.generatedPreviewTestsPath)
        let requiredScenarioNames = Set(matrix.requiredScenarios.map(\.name))
        let checkedScenarioNames = Set(matrix.requiredScenarios
            .filter { strict || matrix.closedPhases.contains($0.phase) }
            .map(\.name))
        
        for screen in matrix.screens {
            problems += missingReason(screen.unit, screen: screen.id, column: "unit")
            problems += missingReason(screen.previews, screen: screen.id, column: "previews")
            problems += missingReason(screen.ui, screen: screen.id, column: "ui")
            
            for suite in screen.unit.names where !suites.contains(suite) {
                problems.append("\(screen.id): unit-сьют \(suite) не найден в \(Self.unitTestsDirectory)")
            }
            for preview in screen.previews.names where generatedPreviewTests.range(of: "\\b\(preview)_Previews\\b", options: .regularExpression) == nil {
                problems.append("\(screen.id): превью \(preview) нет в \(Self.generatedPreviewTestsPath)")
            }
            for scenario in screen.ui.names where !requiredScenarioNames.contains(scenario) || checkedScenarioNames.contains(scenario) {
                problems += try missingScenario(scenario, screen: screen.id)
            }
        }
        
        for scenario in matrix.requiredScenarios where checkedScenarioNames.contains(scenario.name) {
            problems += try missingScenario(scenario.name, screen: "required_scenarios")
        }
        
        if strict {
            let mentioned = Set(matrix.screens.flatMap(\.ui.names))
            for scenario in matrix.requiredScenarios where !mentioned.contains(scenario.name) {
                problems.append("\(scenario.name): обязательный сценарий не указан ни у одного экрана")
            }
            if replacedViews.views.count != matrix.requiredReplacedViews {
                problems.append("replaced-views.yml: \(replacedViews.views.count) заменённых View, нужно \(matrix.requiredReplacedViews)")
            }
        }
        
        return Array(Set(problems)).sorted()
    }
    
    // MARK: - Private
    
    private func requiredScreenIDs(replacedViews: ReplacedViews) throws -> Set<String> {
        let screensURL = root.appending(path: Self.screensDirectory)
        let folders = (try? FileManager.default.contentsOfDirectory(at: screensURL, includingPropertiesForKeys: [.isDirectoryKey])) ?? []
        let folderIDs = folders
            .filter { (try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true }
            .map(\.lastPathComponent)
        return Set(replacedViews.views.map(\.type) + folderIDs)
    }
    
    private func missingReason(_ entries: TestMatrix.Entries, screen: String, column: String) -> [String] {
        guard case .notApplicable(let reason) = entries, reason.trimmingCharacters(in: .whitespaces).isEmpty else { return [] }
        return ["\(screen): \(column): n/a без причины"]
    }
    
    private func missingScenario(_ name: String, screen: String) throws -> [String] {
        var problems: [String] = []
        if try !scenarioCases().contains(name) {
            problems.append("\(screen): сценария \(name) нет в SelectUITestsScenario")
        }
        let method = "func test\(name.prefix(1).uppercased())\(name.dropFirst())("
        if try !swiftFiles(in: Self.uiTestsDirectory).contains(where: { try String(contentsOf: $0, encoding: .utf8).contains(method) }) {
            problems.append("\(screen): нет UI-теста \(method)) в \(Self.uiTestsDirectory)")
        }
        return problems
    }
    
    /// Every case of `SelectUITestsScenario`, including `case a, b` lists.
    private func scenarioCases() throws -> Set<String> {
        let pattern = /case\s+([^\n=]+)/
        return try Set(read(Self.scenariosPath).matches(of: pattern).flatMap { match in
            match.output.1.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        })
    }
    
    private func declaredTypes(in directory: String) throws -> Set<String> {
        let pattern = /(?:struct|class|enum|extension)\s+([A-Za-z0-9_]+)/
        return try Set(swiftFiles(in: directory).flatMap { url in
            try String(contentsOf: url, encoding: .utf8).matches(of: pattern).map { String($0.output.1) }
        })
    }
    
    private func swiftFiles(in directory: String) throws -> [URL] {
        guard let enumerator = FileManager.default.enumerator(at: root.appending(path: directory), includingPropertiesForKeys: nil) else { return [] }
        return enumerator.compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }
    }
    
    private func read(_ path: String) throws -> String {
        try String(contentsOf: root.appending(path: path), encoding: .utf8)
    }
}
