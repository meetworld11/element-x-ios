//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
@testable import SelectToolsKit
import Testing

struct TestMatrixCheckerTests {
    @Test
    func completeMatrixPasses() throws {
        let fixture = try MatrixFixture()
        
        #expect(try fixture.check() == [])
    }
    
    @Test
    func replacedViewWithoutARowFails() throws {
        let fixture = try MatrixFixture(replacedTypes: ["HomeScreen", "RoomScreen"])
        
        #expect(try fixture.check() == ["RoomScreen: нет строки в test-matrix.yml"])
    }
    
    @Test
    func screenFolderWithoutARowFails() throws {
        let fixture = try MatrixFixture(screenFolders: ["HomeScreen", "Catalog"])
        
        #expect(try fixture.check() == ["Catalog: нет строки в test-matrix.yml"])
    }
    
    @Test
    func unknownUnitSuiteFails() throws {
        let fixture = try MatrixFixture(row: row(unit: "[MissingTests]"))
        
        #expect(try fixture.check() == ["HomeScreen: unit-сьют MissingTests не найден в Select/Tests/Sources"])
    }
    
    @Test
    func unknownPreviewFails() throws {
        let fixture = try MatrixFixture(row: row(previews: "[MissingView]"))
        
        #expect(try fixture.check() == ["HomeScreen: превью MissingView нет в Select/PreviewTests/Sources/GeneratedSelectPreviewTests.swift"])
    }
    
    @Test
    func notApplicableWithoutAReasonFails() throws {
        let fixture = try MatrixFixture(row: row(unit: "\"n/a\"", ui: "\"n/a: View only\""))
        
        #expect(try fixture.check() == ["HomeScreen: unit: n/a без причины"])
    }
    
    @Test
    func scenarioOfAClosedPhaseMustExist() throws {
        let open = try MatrixFixture(scenarioCases: [], closedPhases: [])
        let closed = try MatrixFixture(scenarioCases: [], closedPhases: ["P4.2"])
        
        #expect(try open.check() == [])
        #expect(try closed.check() == ["HomeScreen: сценария restoreSession нет в SelectUITestsScenario",
                                       "required_scenarios: сценария restoreSession нет в SelectUITestsScenario"])
    }
    
    @Test
    func scenarioWithoutAUITestFails() throws {
        let fixture = try MatrixFixture(uiTestMethods: [], closedPhases: ["P4.2"])
        
        #expect(try fixture.check() == ["HomeScreen: нет UI-теста func testRestoreSession() в Select/UITests/Sources",
                                        "required_scenarios: нет UI-теста func testRestoreSession() в Select/UITests/Sources"])
    }
    
    @Test
    func strictChecksEveryScenarioAndTheScreenCount() throws {
        let fixture = try MatrixFixture(row: row(ui: "\"n/a: not a flow\""), scenarioCases: [])
        
        #expect(try fixture.check(strict: true) == ["replaced-views.yml: 1 заменённых View, нужно 25",
                                                    "required_scenarios: сценария restoreSession нет в SelectUITestsScenario",
                                                    "restoreSession: обязательный сценарий не указан ни у одного экрана"])
    }
    
    @Test
    func previewNameMustMatchExactly() throws {
        let fixture = try MatrixFixture(row: row(previews: "[HomeScreen]"))
        
        #expect(try fixture.check() == ["HomeScreen: превью HomeScreen нет в Select/PreviewTests/Sources/GeneratedSelectPreviewTests.swift"])
    }
    
    @Test
    func duplicateRowsFail() throws {
        let fixture = try MatrixFixture(row: row() + "\n" + row())
        
        #expect(try fixture.check() == ["HomeScreen: несколько строк в test-matrix.yml"])
    }
    
    @Test
    func scenarioInACaseListIsFound() throws {
        let fixture = try MatrixFixture(scenarioCases: ["login, restoreSession"], closedPhases: ["P4.2"])
        
        #expect(try fixture.check() == [])
    }
    
    // MARK: - Helpers
    
    private func row(unit: String = "[HomeTests]", previews: String = "[SelectHomeScreen]", ui: String = "[restoreSession]") -> String {
        """
          - id: HomeScreen
            unit: \(unit)
            previews: \(previews)
            ui: \(ui)
        """
    }
}

/// A minimal Select tree on disk for `TestMatrixChecker`.
private struct MatrixFixture {
    let root = FileManager.default.temporaryDirectory.appending(path: "select-matrix-\(UUID().uuidString)")
    
    init(replacedTypes: [String] = ["HomeScreen"],
         screenFolders: [String] = ["HomeScreen"],
         row: String = """
           - id: HomeScreen
             unit: [HomeTests]
             previews: [SelectHomeScreen]
             ui: [restoreSession]
         """,
         scenarioCases: [String] = ["restoreSession"],
         uiTestMethods: [String] = ["testRestoreSession"],
         closedPhases: [String] = []) throws {
        let views = replacedTypes.map { "  - type: \($0)\n    upstream: [A.swift]\n    replacement: B.swift" }.joined(separator: "\n")
        try write("views:\n\(views)\n", to: TestMatrixChecker.replacedViewsPath)
        try write("""
        required_replaced_views: 25
        closed_phases: [\(closedPhases.joined(separator: ", "))]
        required_scenarios:
          - name: restoreSession
            phase: P4.2
        screens:
        \(row)
        """, to: TestMatrixChecker.matrixPath)
        for folder in screenFolders {
            try write("struct View { }\n", to: "\(TestMatrixChecker.screensDirectory)/\(folder)/View/Screen.swift")
        }
        try write("struct HomeTests { }\n", to: "\(TestMatrixChecker.unitTestsDirectory)/HomeTests.swift")
        try write("extension SelectPreviewTests { func selectHomeScreen() { SelectHomeScreen_Previews._allPreviews } }\n",
                  to: TestMatrixChecker.generatedPreviewTestsPath)
        try write("enum SelectUITestsScenario {\n" + scenarioCases.map { "    case \($0)\n" }.joined() + "}\n", to: TestMatrixChecker.scenariosPath)
        try write("class Flows {\n" + uiTestMethods.map { "    func \($0)() { }\n" }.joined() + "}\n",
                  to: "\(TestMatrixChecker.uiTestsDirectory)/FlowTests.swift")
    }
    
    func check(strict: Bool = false) throws -> [String] {
        try TestMatrixChecker(root: root).check(strict: strict)
    }
    
    private func write(_ content: String, to path: String) throws {
        let url = root.appending(path: path)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try content.write(to: url, atomically: true, encoding: .utf8)
    }
}
