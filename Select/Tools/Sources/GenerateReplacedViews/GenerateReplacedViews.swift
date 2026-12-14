//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import ArgumentParser
import Foundation
import SelectToolsKit

@main
struct GenerateReplacedViews: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "generate-replaced-views",
                                                    abstract: "Generates SelectReplacedViews.expectedTypes from Select/replaced-views.yml.")
    
    @Option(help: "The manifest, relative to the repository root.")
    var manifest = "Select/replaced-views.yml"
    
    @Option(help: "The generated file, relative to the repository root.")
    var output = "Select/Generated/App/SelectReplacedViews.swift"
    
    @Flag(help: "Fail instead of writing when the generated file is out of date.")
    var check = false
    
    func run() throws {
        let git = try Git.currentRepository()
        let source = try ReplacedViews.load(from: git.repository.appending(path: manifest)).generatedSwift()
        let outputURL = git.repository.appending(path: output)
        
        if check {
            guard (try? String(contentsOf: outputURL, encoding: .utf8)) == source else {
                print("✗ \(output) устарел: запустите generate-replaced-views")
                throw ExitCode.failure
            }
            return
        }
        try source.write(to: outputURL, atomically: true, encoding: .utf8)
    }
}
