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
    
    func forget() {
        try? FileManager.default.removeItem(at: fileURL)
    }
    
    /// Uploads the pending photo, if any, and forgets it once the avatar is set. A cancelled upload leaves the file alone.
    func upload(using userSession: UserSessionProtocol) async {
        guard isPending else { return }
        let clientProxy = userSession.clientProxy
        
        guard case let .success(maxUploadSize) = await clientProxy.maxMediaUploadSize else {
            MXLog.error("The pending avatar waits: no upload size.")
            return
        }
        guard !Task.isCancelled else { return }
        // The preprocessor reads the type from the extension.
        let imageURL = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).jpg")
        do {
            try FileManager.default.copyItem(at: fileURL, to: imageURL)
        } catch {
            MXLog.error("Failed reading the pending avatar: \(error)")
            return
        }
        
        let preprocessor = MediaUploadingPreprocessor(userSettings: userSession.userSettings)
        let processedMedia = await preprocessor.processMedia(at: imageURL, maxUploadSize: maxUploadSize)
        // By now the file may hold the photo of the next user.
        guard !Task.isCancelled else { return }
        guard case let .success(media) = processedMedia else {
            MXLog.error("The pending avatar isn't a usable image, dropping it.")
            forget()
            return
        }
        
        let result = await clientProxy.setUserAvatar(media: media)
        guard !Task.isCancelled else { return }
        switch result {
        case .success:
            forget()
        case .failure(let error):
            MXLog.error("Uploading the pending avatar failed, retrying at the next start: \(error)")
        }
    }
}
