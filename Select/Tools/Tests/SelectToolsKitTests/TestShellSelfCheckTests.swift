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
    func e2eFailsWhenTheStandNamesDoNotResolve() throws {
        let fixture = try ShellFixture()
        try fixture.stub("dscacheutil", "exit 0")
        
        let result = try fixture.run(["e2e"])
        
        #expect(result.status != 0)
        #expect(result.output.contains("/etc/hosts"))
    }
    
    @Test
    func e2eFailsWithoutTheStand() throws {
        let fixture = try ShellFixture()
        // Connection refused.
        try fixture.stub("curl", "exit 7")
        
        let result = try fixture.run(["e2e"])
        
        #expect(result.status != 0)
        #expect(result.output.contains("стенд не поднят"))
    }
    
    @Test
    func e2eFailsWhenSeedingFails() throws {
        let fixture = try ShellFixture()
        try fixture.stubServerScript("seed.py", "exit 1")
        
        let result = try fixture.run(["e2e"])
        
        #expect(result.status != 0)
        #expect(result.output.contains("упало — e2e: seed.py"))
        #expect(!fixture.calls.contains { $0.hasPrefix("swift") }, "No tests without the seed")
    }
    
    @Test
    func e2eFailsWhenItsTestsFail() throws {
        let fixture = try ShellFixture()
        try fixture.stub("swift", "exit 1")
        
        let result = try fixture.run(["e2e"])
        
        #expect(result.status != 0)
        #expect(result.output.contains("упало — SelectE2ETests"))
    }
    
    @Test
    func e2eSeedsTheStandAndTrustsItsCABeforeTheTests() throws {
        let fixture = try ShellFixture()
        
        let result = try fixture.run(["e2e"])
        
        #expect(result.status == 0, "\(result.output)")
        let steps = ["seed.py --post-manager-message", "xcrun simctl create Select e2e iPhone 17", "trust-ca.sh NEW-UDID", "swift run"]
        let positions = steps.map { step in fixture.calls.firstIndex { $0.hasPrefix(step) } }
        #expect(!positions.contains(nil), "\(fixture.calls)")
        #expect(positions.compactMap(\.self) == positions.compactMap(\.self).sorted())
        #expect(fixture.calls.contains { $0.hasPrefix("swift run") && $0.contains("--scheme SelectE2ETests") && $0.hasSuffix("seed={\"code\": \"000000\"}") })
    }
    
    @Test
    func unknownLevelIsAUsageError() throws {
        let fixture = try ShellFixture()
        
        #expect(try fixture.run(["nonsense"]).status == 64)
    }
}

/// A repository with the real `test.sh`, stub `bootstrap.sh`/`xcodegen`, the tools from this package's build, and an
/// e2e stand that answers: the commands `test.sh e2e` runs are stubs that log their calls.
private struct ShellFixture {
    let repository: GitFixture
    private let stubs: URL
    private let server: URL
    private let log: URL
    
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
        let directory = FileManager.default.temporaryDirectory.appending(path: "select-stubs-\(UUID().uuidString)")
        stubs = directory.appending(path: "bin")
        server = directory.appending(path: "select-server")
        log = directory.appending(path: "calls.log")
        try FileManager.default.createDirectory(at: stubs, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: server.appending(path: "scripts"), withIntermediateDirectories: true)
        try stub("xcodegen", "exit 0")
        
        try stub("dscacheutil", "echo 'ip_address: 127.0.0.1'")
        try stub("curl", "exit 0")
        try stub("xcrun", "[ \"$2\" != create ] || echo NEW-UDID")
        try stub("swift", "exit 0")
        try stubServerScript("seed.py", "echo '{\"code\": \"000000\"}'")
        try stubServerScript("trust-ca.sh", "exit 0")
    }
    
    /// The logged calls of the stubs, in order: the name, the arguments and the seed passed to the tests.
    var calls: [String] {
        (try? String(contentsOf: log, encoding: .utf8))?.split(separator: "\n").map(String.init) ?? []
    }
    
    /// Puts `name` in front of the real command.
    func stub(_ name: String, _ body: String) throws {
        try writeScript(stubs.appending(path: name), body)
    }
    
    func stubServerScript(_ name: String, _ body: String) throws {
        try writeScript(server.appending(path: "scripts/\(name)"), body)
    }
    
    private func writeScript(_ url: URL, _ body: String) throws {
        let script = """
        #!/bin/bash
        echo "$(basename "$0") $* seed=${TEST_RUNNER_SELECT_E2E_SEED:-}" >> "\(log.path())"
        \(body)
        
        """
        try script.write(to: url, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: url.path())
    }
    
    func run(_ arguments: [String], environment: [String: String] = [:]) throws -> (status: Int32, output: String) {
        let process = Process()
        process.executableURL = repository.directory.appending(path: "Select/Tools/test.sh")
        process.arguments = arguments
        var processEnvironment = ProcessInfo.processInfo.environment
        processEnvironment["PATH"] = "\(stubs.path()):\(processEnvironment["PATH"] ?? "/usr/bin:/bin")"
        processEnvironment["SELECT_SERVER_DIR"] = server.path()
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
