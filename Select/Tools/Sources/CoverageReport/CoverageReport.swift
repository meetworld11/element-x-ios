//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import ArgumentParser
import Foundation
import SelectToolsKit

@main
struct CoverageReportCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "coverage-report",
                                                    abstract: "Prints Select unit test coverage and enforces Select/Tests/coverage.yml (AC-T3).")
    
    @Option(help: "The SelectUnitTests result bundle.")
    var resultBundle: String
    
    @Option(help: "The coverage configuration.")
    var config = "Select/Tests/coverage.yml"
    
    @Flag(help: "Print every file.")
    var verbose = false
    
    func run() throws {
        let process = Process()
        process.executableURL = URL(filePath: "/usr/bin/xcrun")
        process.arguments = ["xccov", "view", "--report", "--json", resultBundle]
        let output = Pipe()
        process.standardOutput = output
        try process.run()
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            print("✗ xccov не прочитал \(resultBundle)")
            throw ExitCode.failure
        }
        
        let report = try CoverageReport(xccovJSON: data)
        let configuration = try CoverageReport.loadConfiguration(from: URL(filePath: config))
        
        if verbose {
            for file in report.files.sorted(by: { $0.path < $1.path }) {
                print("  \(file.coveredLines)/\(file.executableLines)  \(file.path)")
            }
        }
        let percent = String(format: "%.1f", report.ratio * 100)
        let threshold = String(format: "%.0f", configuration.threshold * 100)
        print("Покрытие Select/Sources: \(percent)% (\(report.coveredLines)/\(report.executableLines)), порог \(threshold)%, enforce: \(configuration.enforce)")
        
        if configuration.enforce, report.ratio < configuration.threshold {
            print("✗ покрытие ниже порога")
            throw ExitCode.failure
        }
    }
}
