//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// Finds or creates the direct chat with someone.
@MainActor
protocol SelectDirectChatsProtocol {
    /// The ID of the direct chat with `userID`, created if there is none yet; `nil` when that fails.
    func roomID(with userID: String) async -> String?
}

/// The upstream way of opening a direct chat (`StartChatScreenViewModel`): the existing one, or a new one
/// with the session's creation parameters.
struct SelectDirectChats: SelectDirectChatsProtocol {
    let clientProxy: ClientProxyProtocol
    let startChatScreenHook: StartChatScreenHookProtocol
    
    func roomID(with userID: String) async -> String? {
        switch clientProxy.directRoomForUserID(userID) {
        case .success(let roomID?):
            return roomID
        case .success(nil):
            switch await clientProxy.createRoom(startChatScreenHook.update(.directRoom(userID: userID))) {
            case .success(let roomID):
                return roomID
            case .failure(let error):
                MXLog.error("Failed creating the direct chat with \(userID): \(error)")
                return nil
            }
        case .failure(let error):
            MXLog.error("Failed finding the direct chat with \(userID): \(error)")
            return nil
        }
    }
}
