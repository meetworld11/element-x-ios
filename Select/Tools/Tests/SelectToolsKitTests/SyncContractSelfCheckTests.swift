//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import CryptoKit
import Foundation
@testable import SelectToolsKit
import Testing

/// AC-S1: `sync-contract.sh` copies the server contract, `--verify` guards the lock and `--check` warns about drift.
struct SyncContractSelfCheckTests {
    @Test
    func syncCopiesTheContractAndTheLock() throws {
        let fixture = try ContractFixture()
        
        let result = try fixture.run([])
        
        #expect(result.status == 0, "\(result.output)")
        #expect(try fixture.client("Select/Docs/backend-api.yaml") == ContractFixture.backendAPI)
        #expect(try fixture.client("Select/TestEnv/test-api.yaml") == ContractFixture.testAPI)
        #expect(try fixture.client("Select/Docs/backend-api.lock") == fixture.lock)
        #expect(!FileManager.default.fileExists(atPath: fixture.clientRoot.appending(path: "Select/Docs/internal-api.yaml").path()))
        #expect(try fixture.run(["--verify"]).status == 0)
    }
    
    @Test
    func verifyFailsWhenACopyIsEdited() throws {
        let fixture = try ContractFixture()
        _ = try fixture.run([])
        try fixture.writeClient("Select/TestEnv/test-api.yaml", ContractFixture.testAPI + "# edited\n")
        
        let result = try fixture.run(["--verify"])
        
        #expect(result.status != 0)
        #expect(result.output.contains("Select/TestEnv/test-api.yaml"))
    }
    
    @Test
    func verifyFailsWhenTheLockVersionDiffers() throws {
        let fixture = try ContractFixture()
        _ = try fixture.run([])
        try fixture.writeClient("Select/Docs/backend-api.lock", fixture.lock.replacingOccurrences(of: "version 1.0.0", with: "version 0.9.0"))
        
        #expect(try fixture.run(["--verify"]).status != 0)
    }
    
    @Test
    func checkWarnsAboutDriftWithoutFailing() throws {
        let fixture = try ContractFixture()
        _ = try fixture.run([])
        #expect(try !fixture.run(["--check"]).output.contains("⚠️"))
        try fixture.writeServer("contract/backend-api.yaml", ContractFixture.backendAPI + "# newer\n")
        
        let result = try fixture.run(["--check"])
        
        #expect(result.status == 0)
        #expect(result.output.contains("⚠️"))
        #expect(result.output.contains("Select/Docs/backend-api.yaml"))
    }
    
    @Test
    func checkWarnsWithoutTheServerRepository() throws {
        let fixture = try ContractFixture()
        
        let result = try fixture.run(["--check"], serverDirectory: "/nonexistent")
        
        #expect(result.status == 0)
        #expect(result.output.contains("⚠️"))
    }
    
    @Test
    func syncTakesTheContractAtARef() throws {
        let fixture = try ContractFixture()
        try fixture.server.run(["tag", "contract-1.0.0"])
        try fixture.writeServer("contract/backend-api.yaml", ContractFixture.backendAPI + "# unreleased\n")
        
        let result = try fixture.run(["contract-1.0.0"])
        
        #expect(result.status == 0, "\(result.output)")
        #expect(try fixture.client("Select/Docs/backend-api.yaml") == ContractFixture.backendAPI)
    }
    
    @Test
    func syncFailsWithoutTheSource() throws {
        let fixture = try ContractFixture()
        
        #expect(try fixture.run([], serverDirectory: "/nonexistent").status != 0)
        #expect(try fixture.run(["no-such-ref"]).status != 0)
    }
}

/// A client tree with the real `sync-contract.sh` and a select-server git repository with a contract.
private struct ContractFixture {
    static let backendAPI = "openapi: 3.1.0\ninfo:\n  title: Backend\n  version: 1.0.0\npaths: {}\n"
    static let testAPI = "openapi: 3.1.0\ninfo:\n  title: Test\n  version: 1.0.0\npaths: {}\n"
    
    let clientRoot: URL
    let serverRoot: URL
    let server: Git
    let lock: String
    
    static let packageRoot = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    
    init() throws {
        let base = FileManager.default.temporaryDirectory.appending(path: "select-contract-\(UUID().uuidString)")
        clientRoot = base.appending(path: "client")
        serverRoot = base.appending(path: "server")
        server = Git(repository: serverRoot)
        lock = "# select-server contract version 1.0.0\n"
            + "\(Self.sha256(Self.backendAPI))  backend-api.yaml\n"
            + "\(Self.sha256(Self.testAPI))  test-api.yaml\n"
        
        let script = try String(contentsOf: Self.packageRoot.appending(path: "sync-contract.sh"), encoding: .utf8)
        try write(script, to: clientRoot.appending(path: "Select/Tools/sync-contract.sh"))
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: clientRoot.appending(path: "Select/Tools/sync-contract.sh").path())
        
        try FileManager.default.createDirectory(at: serverRoot, withIntermediateDirectories: true)
        try server.run(["init", "--quiet"])
        try server.run(["config", "user.name", "Fixture"])
        try server.run(["config", "user.email", "fixture@example.com"])
        try server.run(["config", "commit.gpgsign", "false"])
        try writeServer("contract/backend-api.yaml", Self.backendAPI)
        try writeServer("contract/test-api.yaml", Self.testAPI)
        try writeServer("contract/internal-api.yaml", "internal\n")
        try writeServer("contract/backend-api.lock", lock)
        try server.run(["add", "--all"])
        try server.run(["commit", "--quiet", "-m", "Contract"])
    }
    
    func run(_ arguments: [String], serverDirectory: String? = nil) throws -> (status: Int32, output: String) {
        let process = Process()
        process.executableURL = clientRoot.appending(path: "Select/Tools/sync-contract.sh")
        process.arguments = arguments
        var environment = ProcessInfo.processInfo.environment
        environment["SELECT_SERVER_DIR"] = serverDirectory ?? serverRoot.path()
        process.environment = environment
        
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return (process.terminationStatus, String(decoding: data, as: UTF8.self))
    }
    
    func client(_ path: String) throws -> String {
        try String(contentsOf: clientRoot.appending(path: path), encoding: .utf8)
    }
    
    func writeClient(_ path: String, _ content: String) throws {
        try write(content, to: clientRoot.appending(path: path))
    }
    
    func writeServer(_ path: String, _ content: String) throws {
        try write(content, to: serverRoot.appending(path: path))
    }
    
    private func write(_ content: String, to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try content.write(to: url, atomically: true, encoding: .utf8)
    }
    
    private static func sha256(_ string: String) -> String {
        SHA256.hash(data: Data(string.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}
