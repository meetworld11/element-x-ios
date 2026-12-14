//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import ArgumentParser
import Foundation
import SelectToolsKit

@main
struct DriftReport: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "drift-report",
                                                    abstract: "Prints upstream changes to replaced views and new upstream hooks between two refs.")
    
    @Option(help: "The upstream ref the fork was on.")
    var from: String
    
    @Option(help: "The upstream ref being merged.")
    var to: String
    
    @Option(help: "The manifest, relative to the repository root.")
    var manifest = "Select/replaced-views.yml"
    
    func run() throws {
        let git = try Git.currentRepository()
        let views = try ReplacedViews.load(from: git.repository.appending(path: manifest))
        try print(DriftReporter(git: git, manifest: views).report(from: from, to: to), terminator: "")
    }
}
