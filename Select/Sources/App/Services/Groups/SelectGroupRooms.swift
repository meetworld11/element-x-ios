//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import Foundation
import MatrixRustSDK

/// The Matrix side of Select groups: whether the user is in a group's room, joining it, uploading a cover.
protocol SelectGroupRoomsProtocol {
    /// Whether the user is a member of `roomID` already.
    func isJoined(_ roomID: String) async -> Bool
    /// Joins `roomID`; `false` when that fails.
    func join(_ roomID: String) async -> Bool
    /// Uploads a group cover; its `mxc://` URL, `nil` when that fails.
    func uploadCover(_ imageData: Data) async -> URL?
    /// The group room the user is in, for running it.
    func room(_ roomID: String) async -> JoinedRoomProxyProtocol?
    /// A cover ready for `JoinedRoomProxyProtocol.uploadAvatar(media:)`.
    func coverMedia(_ imageData: Data) async -> MediaInfo?
    /// Sends the join requests of `roomID` on every change while the result is kept, the first ones once the room list has the room.
    func observeJoinRequests(_ roomID: String, onUpdate: @escaping ([KnockRequestProxyProtocol]) -> Void) -> AnyCancellable
}

struct SelectGroupRooms: SelectGroupRoomsProtocol {
    let clientProxy: ClientProxyProtocol
    let userSettings: UserSettings
    /// The first pause before following the join requests again after a failure.
    var joinRequestsRetryInterval: Duration = .seconds(10)
    
    func isJoined(_ roomID: String) async -> Bool {
        if case .joined = await clientProxy.roomForIdentifier(roomID) {
            return true
        }
        return false
    }
    
    func join(_ roomID: String) async -> Bool {
        switch await clientProxy.joinRoom(roomID, via: []) {
        case .success:
            return true
        case .failure(let error):
            MXLog.error("Failed joining the group room \(roomID): \(error)")
            return false
        }
    }
    
    func room(_ roomID: String) async -> JoinedRoomProxyProtocol? {
        if case let .joined(room) = await clientProxy.roomForIdentifier(roomID) {
            return room
        }
        return nil
    }
    
    /// Straight from the SDK room: `JoinedRoomProxy.subscribeForUpdates()` replaces every room subscription of the sliding sync
    /// with its own, and the open chat, which asks for its one only once, would lose it.
    func observeJoinRequests(_ roomID: String, onUpdate: @escaping ([KnockRequestProxyProtocol]) -> Void) -> AnyCancellable {
        let roomList = clientProxy.staticRoomSummaryProvider.roomListPublisher
        let task = Task {
            // After a cold start the room list is still loading.
            for await rooms in roomList.values {
                guard let room = rooms.first(where: { $0.id == roomID })?.room else { continue }
                var retryInterval = joinRequestsRetryInterval
                while !Task.isCancelled {
                    await Self.forwardJoinRequests(of: room, to: onUpdate)
                    // The stream ends only with the task, so this is a failure, e.g. without a connection: wait longer each time.
                    try? await Task.sleep(for: retryInterval)
                    retryInterval = min(retryInterval * 2, Self.joinRequestsMaxRetryInterval)
                }
                return
            }
        }
        return AnyCancellable { task.cancel() }
    }
    
    private static let joinRequestsMaxRetryInterval: Duration = .seconds(300)
    
    /// Returns when the task is cancelled or the room can't be followed.
    private static func forwardJoinRequests(of room: Room, to onUpdate: ([KnockRequestProxyProtocol]) -> Void) async {
        let (stream, continuation) = AsyncStream<[KnockRequest]>.makeStream()
        do {
            let handle = try await room.subscribeToKnockRequests(listener: SDKListener { continuation.yield($0) })
            defer { handle.cancel() }
            for await requests in stream {
                onUpdate(requests.map(KnockRequestProxy.init))
            }
        } catch {
            MXLog.error("Failed following the join requests of \(room.id()): \(error)")
        }
    }
    
    func uploadCover(_ imageData: Data) async -> URL? {
        guard let media = await coverMedia(imageData) else { return nil }
        switch await clientProxy.uploadMedia(media) {
        case .success(let mxcURL):
            return URL(string: mxcURL)
        case .failure(let error):
            MXLog.error("Failed uploading the group cover: \(error)")
            return nil
        }
    }
    
    func coverMedia(_ imageData: Data) async -> MediaInfo? {
        guard case let .success(maxUploadSize) = await clientProxy.maxMediaUploadSize else {
            MXLog.error("No upload size for the group cover.")
            return nil
        }
        // The preprocessor reads the type from the extension.
        let imageURL = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).jpg")
        defer { try? FileManager.default.removeItem(at: imageURL) }
        do {
            try imageData.write(to: imageURL)
        } catch {
            MXLog.error("Failed writing the group cover: \(error)")
            return nil
        }
        let preprocessor = MediaUploadingPreprocessor(userSettings: userSettings)
        guard case let .success(media) = await preprocessor.processMedia(at: imageURL, maxUploadSize: maxUploadSize) else {
            MXLog.error("The group cover isn't a usable image.")
            return nil
        }
        return media
    }
}
