//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// Lists upstream changes that Select has to port by hand after a sync: replaced views and new upstream hooks.
public struct DriftReporter {
    /// New files here may be upstream hooks that supersede ours (R2).
    public static let hooksDirectory = "ElementX/Sources/AppHooks/Hooks"
    
    private let git: Git
    private let manifest: ReplacedViews
    
    public init(git: Git, manifest: ReplacedViews) {
        self.git = git
        self.manifest = manifest
    }
    
    /// A Markdown report; empty when nothing relevant changed between `from` and `to`.
    public func report(from: String, to: String) throws -> String {
        var sections: [String] = []
        
        for view in manifest.views {
            let diff = try git.run(["diff", "--no-color", from, to, "--"] + view.upstream)
            guard !diff.isEmpty else { continue }
            sections.append("""
            ## \(view.type)
            
            Замена: `\(view.replacement)`
            
            ```diff
            \(diff.trimmingCharacters(in: .newlines))
            ```
            """)
        }
        
        let newHooks = try git.run(["diff", "--name-only", "--diff-filter=A", from, to, "--", Self.hooksDirectory])
            .split(separator: "\n")
            .map { "- `\($0)`" }
        if !newHooks.isEmpty {
            sections.append("## Новые upstream-хуки\n\n" + newHooks.joined(separator: "\n"))
        }
        
        guard !sections.isEmpty else { return "" }
        return "# Дрейф заменённых View: \(from) → \(to)\n\n" + sections.joined(separator: "\n\n") + "\n"
    }
}
