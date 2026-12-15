//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// The Matrix side of Select groups: whether the user is in a group's room, joining it, uploading a cover.
@MainActor
protocol SelectGroupRoomsProtocol {
    /// Whether the user is a member of `roomID` already.
    func isJoined(_ roomID: String) async -> Bool
    /// Joins `roomID`; `false` when that fails.
    func join(_ roomID: String) async -> Bool
    /// Uploads a group cover; its `mxc://` URL, `nil` when that fails.
    func uploadCover(_ imageData: Data) async -> URL?
}

struct SelectGroupRooms: SelectGroupRoomsProtocol {
    let clientProxy: ClientProxyProtocol
    let userSettings: UserSettings
    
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
    
    func uploadCover(_ imageData: Data) async -> URL? {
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
        switch await clientProxy.uploadMedia(media) {
        case .success(let mxcURL):
            return URL(string: mxcURL)
        case .failure(let error):
            MXLog.error("Failed uploading the group cover: \(error)")
            return nil
        }
    }
}
