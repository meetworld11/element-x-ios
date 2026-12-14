//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import ArgumentParser
import Foundation
import SelectToolsKit

@main
struct GenerateTokens: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "generate-tokens",
                                                    abstract: "Generates the Select design tokens (Swift + SelectColors.xcassets) from Select/DesignSystem/tokens.json.")
    
    @Option(help: "The exported Figma tokens, relative to the repository root.")
    var tokens = "Select/DesignSystem/tokens.json"
    
    @Option(help: "The output directory, relative to the repository root.")
    var outputDirectory = "Select/Generated/App"
    
    @Flag(help: "Fail instead of writing when a generated file is out of date.")
    var check = false
    
    private static let swiftFileName = "SelectTokens.swift"
    private static let catalogName = "SelectColors.xcassets"
    
    func run() throws {
        let git = try Git.currentRepository()
        let files = try DesignTokens.load(from: git.repository.appending(path: tokens))
            .generatedFiles(swiftFileName: Self.swiftFileName, catalogName: Self.catalogName)
        let outputURL = git.repository.appending(path: outputDirectory)
        let catalogURL = outputURL.appending(path: Self.catalogName)
        let staleFiles = existingFiles(in: catalogURL).subtracting(files.keys)
        
        if check {
            let outdated = files.filter { path, contents in
                (try? String(contentsOf: outputURL.appending(path: path), encoding: .utf8)) != contents
            }
            .keys.sorted() + staleFiles.sorted()
            guard outdated.isEmpty else {
                print("✗ Токены устарели: \(outdated.joined(separator: ", ")). Запустите generate-tokens")
                throw ExitCode.failure
            }
            return
        }
        
        for path in staleFiles {
            try FileManager.default.removeItem(at: outputURL.appending(path: path).deletingLastPathComponent())
        }
        for (path, contents) in files {
            let url = outputURL.appending(path: path)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try contents.write(to: url, atomically: true, encoding: .utf8)
        }
    }
    
    /// The `Contents.json` files under the catalog, relative to the output directory.
    private func existingFiles(in catalogURL: URL) -> Set<String> {
        guard let enumerator = FileManager.default.enumerator(at: catalogURL, includingPropertiesForKeys: nil) else { return [] }
        let prefix = catalogURL.deletingLastPathComponent().standardizedFileURL.path + "/"
        return Set(enumerator.compactMap { item -> String? in
            guard let url = item as? URL, url.lastPathComponent == "Contents.json" else { return nil }
            return String(url.standardizedFileURL.path.dropFirst(prefix.count))
        })
    }
}
