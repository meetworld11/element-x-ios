//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import MatrixRustSDK

/// Someone else on the stand with a real encrypted device, so the app has real messages to decrypt.
///
/// Like the app, it gives the account its cross-signing identity at the first sign-in: the app takes one for granted in
/// everyone it has a direct chat with.
final class SelectStandPeer {
    let userID: String
    private let client: Client
    private let syncService: SyncService
    
    init(jwt: String) async throws {
        client = try await ClientBuilder()
            .homeserverUrl(url: SelectStand.homeserver)
            .slidingSyncVersionBuilder(versionBuilder: .discoverUnstable)
            .inMemoryStore()
            .autoEnableCrossSigning(autoEnableCrossSigning: true)
            .build()
        try await client.customLoginWithJwt(jwt: jwt, initialDeviceName: "e2e peer", deviceId: nil)
        await client.encryption().waitForE2eeInitializationTasks()
        userID = try client.userId()
        syncService = try await client.syncService().finish()
    }
    
    func signOut() async throws {
        await syncService.stop()
        try await client.logout()
    }
    
    /// Creates a direct chat the way the app does and returns its room ID.
    func startDirectChat(with userID: String) async throws -> String {
        try await client.createRoom(request: .init(name: nil,
                                                   isEncrypted: true,
                                                   isDirect: true,
                                                   visibility: .private,
                                                   preset: .trustedPrivateChat,
                                                   invite: [userID],
                                                   historyVisibilityOverride: .invited))
    }
    
    /// Waits until this device knows that `userID` is in the room: only then its messages are encrypted for them.
    func waitForMember(_ userID: String, in roomID: String) async throws {
        let room = try await room(roomID)
        _ = try await eventually("\(userID) joined \(roomID) for the peer") {
            try? await room.member(userId: userID).membership == .join ? true : nil
        }
    }
    
    func send(_ text: String, to roomID: String) async throws {
        _ = try await room(roomID).timeline().send(msg: messageEventContentFromMarkdown(md: text))
    }
    
    private func room(_ roomID: String) async throws -> Room {
        // Not at the sign-in: stopping a sync that has only just started never returns. Starting it again does nothing.
        await syncService.start()
        return try await eventually("the peer synced \(roomID)") { [client] in
            try client.getRoom(roomId: roomID)
        }
    }
}
