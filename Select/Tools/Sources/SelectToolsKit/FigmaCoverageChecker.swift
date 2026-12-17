//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// A row of `Select/Docs/figma-coverage.md`: one frame of the Figma page «Экраны».
public struct FigmaFrame: Equatable, Sendable {
    public enum Status: String, Sendable {
        case done, pending, obsolete
    }
    
    /// A state of a preview: `SelectHomeScreen/Chats`, with ` (dark)` when the frame shows the dark theme.
    public struct Preview: Equatable, Sendable {
        public let view: String
        public let state: String
        
        init?(_ text: String) {
            guard let match = text.wholeMatch(of: /([A-Za-z0-9_]+)\/(.+?)(?: \(dark\))?/) else { return nil }
            view = String(match.output.1)
            state = String(match.output.2)
        }
        
        /// The beginning of the reference's file name, as SnapshotTesting writes it.
        var snapshotPrefix: String {
            let name = state.replacing(/\W+/, with: "-").trimmingCharacters(in: CharacterSet(charactersIn: "-"))
            return "\(view.prefix(1).lowercased())\(view.dropFirst()).\(name)-light-"
        }
    }
    
    public let id: String
    public let name: String
    public let preview: String
    public let status: String
    public let reason: String
}

/// Checks `Select/Docs/figma-coverage.md` against the previews in the code (AC-C1); all paths are relative to the repository root.
public struct FigmaCoverageChecker {
    public static let coveragePath = "Select/Docs/figma-coverage.md"
    public static let snapshotsDirectory = "Select/PreviewTests/Sources/__Snapshots__/SelectPreviewTests"
    /// The references of the UI tests: a frame without a preview, such as a system sheet, can be compared with one (`UI: testName-1`).
    public static let uiSnapshotsDirectory = "Select/UITests/Sources/__Snapshots__/SelectApplication"
    
    private let root: URL
    
    public init(root: URL) {
        self.root = root
    }
    
    /// Problems found; empty means the coverage holds. `strict` also wants every frame `done` or `obsolete`.
    public func check(strict: Bool) throws -> [String] {
        let frames = try Self.frames(in: read(Self.coveragePath))
        guard !frames.isEmpty else { return ["\(Self.coveragePath): нет ни одного кадра"] }
        
        let generatedPreviewTests = try read(TestMatrixChecker.generatedPreviewTestsPath)
        let snapshots = try FileManager.default.contentsOfDirectory(atPath: root.appending(path: Self.snapshotsDirectory).path(percentEncoded: false))
        let uiSnapshots = (try? FileManager.default.contentsOfDirectory(atPath: root.appending(path: Self.uiSnapshotsDirectory).path(percentEncoded: false))) ?? []
        var problems: [String] = []
        
        for id in Set(frames.map(\.id)) where frames.count(where: { $0.id == id }) > 1 {
            problems.append("\(id): несколько строк")
        }
        
        for frame in frames {
            let title = "\(frame.id) «\(frame.name)»"
            guard let status = FigmaFrame.Status(rawValue: frame.status) else {
                problems.append("\(title): неизвестный статус «\(frame.status)»")
                continue
            }
            
            if strict, status == .pending {
                problems.append("\(title): pending")
            }
            if status == .obsolete, frame.reason.isEmpty {
                problems.append("\(title): obsolete без причины")
            }
            
            if frame.preview.isEmpty {
                if status == .done {
                    problems.append("\(title): done без превью")
                } else if status == .pending, frame.reason.isEmpty {
                    problems.append("\(title): нет ни превью, ни причины")
                }
            } else if let step = frame.preview.wholeMatch(of: /UI: (test\w+(?:-\d+)?)/)?.output.1 {
                if !uiSnapshots.contains("selectUITests.\(step).png") {
                    problems.append("\(title): нет эталона UI-теста \(step)")
                }
            } else if let preview = FigmaFrame.Preview(frame.preview) {
                if generatedPreviewTests.range(of: "\\b\(preview.view)_Previews\\b", options: .regularExpression) == nil {
                    problems.append("\(title): превью \(preview.view) нет в \(TestMatrixChecker.generatedPreviewTestsPath)")
                } else if !snapshots.contains(where: { $0.hasPrefix(preview.snapshotPrefix) }) {
                    problems.append("\(title): нет эталона для состояния \(preview.view)/\(preview.state)")
                }
            } else {
                problems.append("\(title): превью «\(frame.preview)» не в виде View/Состояние")
            }
        }
        
        return problems.sorted()
    }
    
    /// The table rows whose first cell is a Figma node ID: `| id | Кадр | View | Превью | Статус | Причина |`.
    static func frames(in markdown: String) throws -> [FigmaFrame] {
        try markdown.split(separator: "\n").compactMap { line in
            let cells = line.split(separator: "|", omittingEmptySubsequences: false)
                .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: " `")) }
            guard cells.count > 1, cells[1].wholeMatch(of: /\d+:\d+/) != nil else { return nil }
            guard cells.count == 8 else { throw FigmaCoverageError.malformedRow(String(line)) }
            return FigmaFrame(id: cells[1], name: cells[2], preview: cells[4], status: cells[5], reason: cells[6])
        }
    }
    
    // MARK: - Private
    
    private func read(_ path: String) throws -> String {
        try String(contentsOf: root.appending(path: path), encoding: .utf8)
    }
}

public enum FigmaCoverageError: LocalizedError, Equatable {
    case malformedRow(String)
    
    public var errorDescription: String? {
        switch self {
        case .malformedRow(let row): "figma-coverage.md: в строке не шесть колонок: \(row)"
        }
    }
}
