//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// The photo picked at registration, uploaded as the Matrix avatar once a session runs.
///
/// It waits in a file, so an upload that fails, or an app killed before it, retries at the next session start.
struct SelectPendingAvatar {
    let fileURL: URL
    
    static let live = SelectPendingAvatar(fileURL: .applicationSupportDirectory.appending(path: "select-pending-avatar"))
    
    var isPending: Bool {
        FileManager.default.fileExists(atPath: fileURL.path(percentEncoded: false))
    }
    
    func save(_ data: Data) {
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: fileURL, options: .completeFileProtection)
        } catch {
            MXLog.error("Failed saving the pending avatar: \(error)")
        }
    }
    
    /// Uploads the pending photo, if any, and forgets it once the avatar is set.
    func upload(using userSession: UserSessionProtocol) async {
        guard isPending else { return }
        let clientProxy = userSession.clientProxy
        
        guard case let .success(maxUploadSize) = await clientProxy.maxMediaUploadSize else {
            MXLog.error("The pending avatar waits: no upload size.")
            return
        }
        // The preprocessor reads the type from the extension.
        let imageURL = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).jpg")
        do {
            try FileManager.default.copyItem(at: fileURL, to: imageURL)
        } catch {
            MXLog.error("Failed reading the pending avatar: \(error)")
            return
        }
        
        let preprocessor = MediaUploadingPreprocessor(userSettings: userSession.userSettings)
        guard case let .success(media) = await preprocessor.processMedia(at: imageURL, maxUploadSize: maxUploadSize) else {
            MXLog.error("The pending avatar isn't a usable image, dropping it.")
            try? FileManager.default.removeItem(at: fileURL)
            return
        }
        
        switch await clientProxy.setUserAvatar(media: media) {
        case .success:
            try? FileManager.default.removeItem(at: fileURL)
        case .failure(let error):
            MXLog.error("Uploading the pending avatar failed, retrying at the next start: \(error)")
        }
    }
}
