//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import Foundation
import Observation

/// The blocked people of «Приватность», with their names.
@Observable
final class SelectBlockedUsersModel {
    private(set) var userIDs: [String]
    private(set) var unblockingUserID: String?
    private(set) var hasFailed = false
    
    @ObservationIgnored private let blockedUsers: SelectBlockedUsersProtocol
    @ObservationIgnored private var cancellable: AnyCancellable?
    private let userProfiles: SelectUserProfiles
    
    init(blockedUsers: SelectBlockedUsersProtocol, userProfiles: SelectUserProfiles) {
        self.blockedUsers = blockedUsers
        self.userProfiles = userProfiles
        userIDs = blockedUsers.userIDsPublisher.value ?? []
        cancellable = blockedUsers.userIDsPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] userIDs in
                self?.userIDs = userIDs ?? []
            }
    }
    
    /// The person's name, their Matrix ID until it loads.
    func name(of userID: String) -> String {
        userProfiles.name(of: userID) ?? userID
    }
    
    func avatarURL(of userID: String) -> URL? {
        userProfiles.avatarURL(of: userID)
    }
    
    func loadProfiles() async {
        await userProfiles.load(userIDs)
    }
    
    /// The person leaves the list when the sync says so.
    func unblock(_ userID: String) async {
        guard unblockingUserID == nil else { return }
        unblockingUserID = userID
        defer { unblockingUserID = nil }
        
        if await !blockedUsers.unblock(userID) {
            hasFailed = true
        }
    }
    
    /// Back to the screen after the alert.
    func dismissFailure() {
        hasFailed = false
    }
}
