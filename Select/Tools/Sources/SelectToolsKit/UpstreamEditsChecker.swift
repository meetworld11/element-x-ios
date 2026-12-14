//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// Compares the fork with the upstream merge base and checks every touched upstream file against the registry.
public struct UpstreamEditsChecker {
    public enum Violation: Equatable, CustomStringConvertible {
        case notInRegistry(path: String)
        case overBudget(path: String, changedLines: Int, budget: Int)
        case binaryChange(path: String)
        case addedFileExistsUpstream(path: String)
        case autoMockableInAddedFile(path: String)
        case totalBudgetOverLimit(budget: Int, limit: Int)
        
        public var description: String {
            switch self {
            case .notInRegistry(let path):
                "\(path): правки upstream-файла нет в реестре Select/upstream-exceptions.yml"
            case .overBudget(let path, let changedLines, let budget):
                "\(path): изменено \(changedLines) строк при бюджете \(budget)"
            case .binaryChange(let path):
                "\(path): бинарное изменение upstream-файла"
            case .addedFileExistsUpstream(let path):
                "\(path): записан в added, но файл есть в upstream"
            case .autoMockableInAddedFile(let path):
                "\(path): `sourcery: AutoMockable` в added-файле добавит мок в закоммиченный GeneratedMocks.swift upstream"
            case .totalBudgetOverLimit(let budget, let limit):
                "сумма max_changed_lines = \(budget) больше лимита total_budget_limit = \(limit)"
            }
        }
    }
    
    public struct FileUsage: Equatable {
        public let path: String
        public let changedLines: Int
        public let budget: Int
    }
    
    public struct Report {
        public let violations: [Violation]
        public let usage: [FileUsage]
        public let addedFiles: [String]
        /// Registry entries without a matching change: upstream took the edit or it was reverted; remove them.
        public let staleEntries: [String]
        public let totalBudget: Int
        public let totalBudgetLimit: Int
        
        public var changedLines: Int {
            usage.reduce(0) { $0 + $1.changedLines }
        }
    }
    
    /// Paths that are ours and never count as upstream edits.
    public static let ownPathspec = ":(exclude)Select"
    
    private let git: Git
    private let registry: UpstreamExceptions
    
    public init(git: Git, registry: UpstreamExceptions) {
        self.git = git
        self.registry = registry
    }
    
    /// Checks the committed changes between `merge-base(HEAD, base)` and `HEAD`, or with `inIndex`
    /// the staged result of an uncommitted merge of `base` (step 4 of `sync-upstream.sh`).
    public func check(base: String, inIndex: Bool = false) throws -> Report {
        let range = try inIndex ? DiffRange.index(base: base) : DiffRange.commits(mergeBase: git.mergeBase("HEAD", base))
        let statuses = try nameStatus(range)
        
        var violations: [Violation] = []
        var usage: [FileUsage] = []
        var addedFiles: [String] = []
        
        for change in try numstat(range) {
            if registry.isAdded(change.path) {
                if statuses[change.path] != "A" {
                    violations.append(.addedFileExistsUpstream(path: change.path))
                } else if try git.show(change.path, at: range.contentRevision)?.contains("sourcery: AutoMockable") == true {
                    violations.append(.autoMockableInAddedFile(path: change.path))
                }
                addedFiles.append(change.path)
                continue
            }
            
            guard let entry = registry.modifiedEntry(for: change.path) else {
                violations.append(.notInRegistry(path: change.path))
                continue
            }
            
            guard let changedLines = change.changedLines else {
                violations.append(.binaryChange(path: change.path))
                continue
            }
            
            usage.append(FileUsage(path: change.path, changedLines: changedLines, budget: entry.maxChangedLines))
            if changedLines > entry.maxChangedLines {
                violations.append(.overBudget(path: change.path, changedLines: changedLines, budget: entry.maxChangedLines))
            }
        }
        
        let changedPaths = Set(usage.map(\.path) + addedFiles)
        let staleEntries = (registry.modified.map(\.path) + registry.added.map(\.path)).filter { !changedPaths.contains($0) }
        
        if registry.totalBudget > registry.totalBudgetLimit {
            violations.append(.totalBudgetOverLimit(budget: registry.totalBudget, limit: registry.totalBudgetLimit))
        }
        
        return Report(violations: violations,
                      usage: usage,
                      addedFiles: addedFiles,
                      staleEntries: staleEntries,
                      totalBudget: registry.totalBudget,
                      totalBudgetLimit: registry.totalBudgetLimit)
    }
    
    // MARK: - Private
    
    private enum DiffRange {
        case commits(mergeBase: String)
        case index(base: String)
        
        var arguments: [String] {
            switch self {
            case .commits(let mergeBase): [mergeBase, "HEAD"]
            case .index(let base): ["--cached", base]
            }
        }
        
        /// `git show <revision>:<path>`; an empty revision reads the index.
        var contentRevision: String {
            switch self {
            case .commits: "HEAD"
            case .index: ""
            }
        }
    }
    
    private struct Change {
        let path: String
        /// `nil` for binary files.
        let changedLines: Int?
    }
    
    private func numstat(_ range: DiffRange) throws -> [Change] {
        try git.run(["diff", "--numstat", "--no-renames"] + range.arguments + ["--", ".", Self.ownPathspec])
            .split(separator: "\n")
            .compactMap { line in
                let fields = line.split(separator: "\t", maxSplits: 2).map(String.init)
                guard fields.count == 3 else { return nil }
                guard let added = Int(fields[0]), let deleted = Int(fields[1]) else {
                    return Change(path: fields[2], changedLines: nil)
                }
                return Change(path: fields[2], changedLines: added + deleted)
            }
    }
    
    private func nameStatus(_ range: DiffRange) throws -> [String: String] {
        let lines = try git.run(["diff", "--name-status", "--no-renames"] + range.arguments + ["--", ".", Self.ownPathspec])
            .split(separator: "\n")
        return lines.reduce(into: [:]) { statuses, line in
            let fields = line.split(separator: "\t", maxSplits: 1).map(String.init)
            if fields.count == 2 {
                statuses[fields[1]] = fields[0]
            }
        }
    }
}
