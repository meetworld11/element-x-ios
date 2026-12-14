//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import ArgumentParser
import Foundation
import SelectToolsKit

@main
struct GenerateContractExamples: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "generate-contract-examples",
                                                    abstract: "Generates SelectContract.operations (operations and JSON examples) from the backend contract copy.")
    
    @Option(help: "The contract copy, relative to the repository root.")
    var contract = "Select/Docs/backend-api.yaml"
    
    @Option(help: "The generated Swift file, relative to the repository root.")
    var output = "Select/Generated/App/SelectContractExamples.swift"
    
    @Flag(help: "Fail instead of writing when the generated file is out of date.")
    var check = false
    
    func run() throws {
        let git = try Git.currentRepository()
        let yaml = try String(contentsOf: git.repository.appending(path: contract), encoding: .utf8)
        let source = try ContractExamples(yaml: yaml).renderSwift(source: contract)
        let outputURL = git.repository.appending(path: output)
        
        if check {
            guard (try? String(contentsOf: outputURL, encoding: .utf8)) == source else {
                print("✗ \(output) устарел. Запустите generate-contract-examples")
                throw ExitCode.failure
            }
            return
        }
        try source.write(to: outputURL, atomically: true, encoding: .utf8)
    }
}
