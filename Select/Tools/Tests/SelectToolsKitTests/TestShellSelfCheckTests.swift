//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
@testable import SelectToolsKit
import Testing

/// AC-T1: `test.sh` exits non-zero when a level fails. Runs the real script in a throwaway repository with stubs.
struct TestShellSelfCheckTests {
    @Test
    func forkFailsOnAnUpstreamEditOutsideTheRegistry() throws {
        let fixture = try ShellFixture()
        try fixture.repository.commit(["App/Upstream.swift": "edited by the fork\n"], message: "Fork edit")
        
        let result = try fixture.run(["fork"])
        
        #expect(result.status != 0)
        #expect(result.output.contains("App/Upstream.swift"))
    }
    
    @Test
    func forkPassesWithoutUpstreamEdits() throws {
        let fixture = try ShellFixture()
        try fixture.repository.commit(["Select/Ours.swift": "// ours\n"], message: "Select code")
        
        let result = try fixture.run(["fork"])
        
        #expect(result.status == 0, "\(result.output)")
    }
    
    @Test
    func upstreamFailsWhenTheUpstreamTestsFail() throws {
        let fixture = try ShellFixture()
        
        let result = try fixture.run(["upstream"], environment: ["TEST_SH_UPSTREAM_CMD": "false"])
        
        #expect(result.status != 0)
    }
    
    @Test
    func e2eFailsWithoutTheStand() throws {
        let fixture = try ShellFixture()
        
        let result = try fixture.run(["e2e"])
        
        #expect(result.status != 0)
        #expect(result.output.contains("стенд не поднят"))
    }
    
    @Test
    func unknownLevelIsAUsageError() throws {
        let fixture = try ShellFixture()
        
        #expect(try fixture.run(["nonsense"]).status == 64)
    }
}

/// A repository with the real `test.sh`, stub `bootstrap.sh`/`xcodegen`, and the tools from this package's build.
private struct ShellFixture {
    let repository: GitFixture
    private let stubs: URL
    
    static let packageRoot = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    
    init() throws {
        repository = try GitFixture(upstreamFiles: ["App/Upstream.swift": "upstream\n"])
        try repository.git.run(["tag", "release/1.0.0"])
        try repository.git.run(["update-ref", "refs/remotes/upstream/develop", "upstream"])
        
        let testScript = try String(contentsOf: Self.packageRoot.appending(path: "test.sh"), encoding: .utf8)
        try repository.commit(["Select/Tools/test.sh": testScript,
                               "Select/Tools/bootstrap.sh": "#!/bin/bash\nexit 0\n",
                               "Select/upstream-exceptions.yml": "total_budget_limit: 182\nmodified: []\nadded: []\n"],
                              message: "Select tools")
        try repository.git.run(["update-index", "--chmod=+x", "Select/Tools/test.sh", "Select/Tools/bootstrap.sh"])
        try repository.git.run(["commit", "--quiet", "-m", "Executable"])
        for script in ["Select/Tools/test.sh", "Select/Tools/bootstrap.sh"] {
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: repository.directory.appending(path: script).path())
        }
        
        // Outside the repository, so fixture commits never pick the stubs up.
        stubs = FileManager.default.temporaryDirectory.appending(path: "select-stubs-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: stubs, withIntermediateDirectories: true)
        let xcodegen = stubs.appending(path: "xcodegen")
        try "#!/bin/bash\nexit 0\n".write(to: xcodegen, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: xcodegen.path())
    }
    
    func run(_ arguments: [String], environment: [String: String] = [:]) throws -> (status: Int32, output: String) {
        let process = Process()
        process.executableURL = repository.directory.appending(path: "Select/Tools/test.sh")
        process.arguments = arguments
        var processEnvironment = ProcessInfo.processInfo.environment
        processEnvironment["PATH"] = "\(stubs.path()):\(processEnvironment["PATH"] ?? "/usr/bin:/bin")"
        processEnvironment["SELECT_TOOLS_BIN_DIR"] = Self.packageRoot.appending(path: ".build/debug").path()
        processEnvironment.merge(environment) { _, new in new }
        process.environment = processEnvironment
        
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return (process.terminationStatus, String(decoding: data, as: UTF8.self))
    }
}
