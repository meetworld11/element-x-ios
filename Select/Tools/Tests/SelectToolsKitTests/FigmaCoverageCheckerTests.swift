//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
@testable import SelectToolsKit
import Testing

struct FigmaCoverageCheckerTests {
    @Test
    func coveredFramesPass() throws {
        let fixture = try CoverageFixture(rows: ["| `1:2` | Чаты | `HomeScreen` | `SelectHomeScreen/Chats` | done | |",
                                                 "| `1:3` | Чаты, тёмный | `HomeScreen` | `SelectHomeScreen/My cities (dark)` | done | |",
                                                 "| `1:4` | Старый кадр | — | | obsolete | Заменён 1:2 |"])
        
        #expect(try fixture.check() == [])
        #expect(try fixture.check(strict: true) == [])
    }
    
    @Test
    func doneWithoutAPreviewInTheCodeFails() throws {
        let fixture = try CoverageFixture(rows: ["| `1:2` | Чаты | `HomeScreen` | `MissingScreen/Chats` | done | |",
                                                 "| `1:3` | Город | `HomeScreen` | `SelectHomeScreen/Missing` | done | |",
                                                 "| `1:4` | Поиск | `HomeScreen` | | done | |",
                                                 "| `1:5` | Меню | `HomeScreen` | `SelectHomeScreen` | done | |"])
        
        #expect(try fixture.check() == ["1:2 «Чаты»: превью MissingScreen нет в Select/PreviewTests/Sources/GeneratedSelectPreviewTests.swift",
                                        "1:3 «Город»: нет эталона для состояния SelectHomeScreen/Missing",
                                        "1:4 «Поиск»: done без превью",
                                        "1:5 «Меню»: превью «SelectHomeScreen» не в виде View/Состояние"])
    }
    
    @Test
    func aUITestReferenceCoversAFrame() throws {
        let fixture = try CoverageFixture(rows: ["| `1:2` | Дата рождения | `BirthDatePicker` | `UI: testRegistration-1` | done | |",
                                                 "| `1:3` | Лист | `Sheet` | `UI: testMissing-2` | done | |"])
        
        #expect(try fixture.check() == ["1:3 «Лист»: нет эталона UI-теста testMissing-2"])
    }
    
    @Test
    func pendingFailsOnlyWhenStrict() throws {
        let fixture = try CoverageFixture(rows: ["| `1:2` | Чаты | `HomeScreen` | `SelectHomeScreen/Chats` | pending | |",
                                                 "| `1:3` | Опрос | — | | pending | Нет в приложении |"])
        
        #expect(try fixture.check() == [])
        #expect(try fixture.check(strict: true) == ["1:2 «Чаты»: pending", "1:3 «Опрос»: pending"])
    }
    
    @Test
    func missingReasonsFail() throws {
        let fixture = try CoverageFixture(rows: ["| `1:2` | Чаты | — | | obsolete | |",
                                                 "| `1:3` | Опрос | — | | pending | |"])
        
        #expect(try fixture.check() == ["1:2 «Чаты»: obsolete без причины", "1:3 «Опрос»: нет ни превью, ни причины"])
    }
    
    @Test
    func unknownStatusAndRepeatedFrameFail() throws {
        let fixture = try CoverageFixture(rows: ["| `1:2` | Чаты | `HomeScreen` | `SelectHomeScreen/Chats` | pending | |",
                                                 "| `1:2` | Чаты | `HomeScreen` | `SelectHomeScreen/Chats` | ready | |"])
        
        #expect(try fixture.check() == ["1:2 «Чаты»: неизвестный статус «ready»", "1:2: несколько строк"])
    }
    
    @Test
    func malformedOrEmptyTableFails() throws {
        let malformed = try CoverageFixture(rows: ["| `1:2` | Чаты | done |"])
        let empty = try CoverageFixture(rows: [])
        
        #expect(throws: FigmaCoverageError.malformedRow("| `1:2` | Чаты | done |")) { try malformed.check() }
        #expect(try empty.check() == ["Select/Docs/figma-coverage.md: нет ни одного кадра"])
    }
}

/// A repository with one preview, `SelectHomeScreen`, in the states «Chats» and «My cities», and one UI test reference.
private final class CoverageFixture {
    private let root = FileManager.default.temporaryDirectory.appending(path: "figma-coverage-\(UUID().uuidString)")
    
    init(rows: [String]) throws {
        let header = ["# Кадры", "", "| id | Кадр | View | Превью | Статус | Причина |", "|---|---|---|---|---|---|"]
        try write((header + rows).joined(separator: "\n"), to: FigmaCoverageChecker.coveragePath)
        try write("for preview in SelectHomeScreen_Previews._allPreviews { }", to: TestMatrixChecker.generatedPreviewTestsPath)
        for state in ["Chats", "My-cities"] {
            try write("", to: "\(FigmaCoverageChecker.snapshotsDirectory)/selectHomeScreen.\(state)-light-ru-RU.png")
        }
        try write("", to: "\(FigmaCoverageChecker.uiSnapshotsDirectory)/selectUITests.testRegistration-1.png")
    }
    
    deinit {
        try? FileManager.default.removeItem(at: root)
    }
    
    func check(strict: Bool = false) throws -> [String] {
        try FigmaCoverageChecker(root: root).check(strict: strict)
    }
    
    private func write(_ text: String, to path: String) throws {
        let url = root.appending(path: path)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try text.write(to: url, atomically: true, encoding: .utf8)
    }
}
