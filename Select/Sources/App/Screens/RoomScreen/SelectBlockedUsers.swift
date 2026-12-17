//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// Who the user has blocked, and unblocking them.
protocol SelectBlockedUsersProtocol {
    /// `nil` until the list has loaded.
    var userIDsPublisher: CurrentValuePublisher<[String]?, Never> { get }
    /// `false` when that fails.
    func unblock(_ userID: String) async -> Bool
}

struct SelectBlockedUsers: SelectBlockedUsersProtocol {
    let clientProxy: ClientProxyProtocol
    
    var userIDsPublisher: CurrentValuePublisher<[String]?, Never> {
        clientProxy.ignoredUsersPublisher
    }
    
    func unblock(_ userID: String) async -> Bool {
        switch await clientProxy.unignoreUser(userID) {
        case .success:
            return true
        case .failure(let error):
            MXLog.error("Failed unblocking \(userID): \(error)")
            return false
        }
    }
}
