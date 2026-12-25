//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// Finds or creates the direct chat with someone.
protocol SelectDirectChatsProtocol {
    /// The ID of the direct chat with `userID`, created if there is none yet; `nil` when that fails.
    func findOrCreateRoom(with userID: String) async -> String?
}

/// The upstream way of opening a direct chat (`StartChatScreenViewModel`): the existing one, or a new one
/// with the session's creation parameters.
final class SelectDirectChats: SelectDirectChatsProtocol {
    private let clientProxy: ClientProxyProtocol
    private let startChatScreenHook: StartChatScreenHookProtocol
    /// By user ID: a second tap gets the chat of the first one instead of creating another.
    private var runningTasks: [String: Task<String?, Never>] = [:]
    
    init(clientProxy: ClientProxyProtocol, startChatScreenHook: StartChatScreenHookProtocol) {
        self.clientProxy = clientProxy
        self.startChatScreenHook = startChatScreenHook
    }
    
    func findOrCreateRoom(with userID: String) async -> String? {
        if let runningTask = runningTasks[userID] {
            return await runningTask.value
        }
        let task = Task { await requestRoom(with: userID) }
        runningTasks[userID] = task
        defer { runningTasks[userID] = nil }
        return await task.value
    }
    
    private func requestRoom(with userID: String) async -> String? {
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
