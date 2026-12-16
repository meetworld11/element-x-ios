//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Observation

/// The platform roles of the people who write in groups, asked from the backend once per session and in batches.
@Observable
final class SelectSenderRoles {
    /// How many users `GET /roles` takes at once.
    static let batchLimit = 100
    
    private(set) var roles: [String: SelectPlatformRole] = [:]
    
    @ObservationIgnored private var requested: Set<String> = []
    @ObservationIgnored private var pending: [String] = []
    private let batchDelay: Duration
    
    init(batchDelay: Duration = .milliseconds(100)) {
        self.batchDelay = batchDelay
    }
    
    /// Loads the role of `userID`, together with the others asked for at the same time. A failure is asked again next time.
    func load(_ userID: String, using apiClient: SelectAPIClientProtocol) async {
        guard requested.insert(userID).inserted else { return }
        pending.append(userID)
        // The first one sends the batch.
        guard pending.count == 1 else { return }
        try? await Task.sleep(for: batchDelay)
        
        let userIDs = pending
        pending = []
        for start in stride(from: 0, to: userIDs.count, by: Self.batchLimit) {
            let batch = Array(userIDs[start..<min(start + Self.batchLimit, userIDs.count)])
            switch await apiClient.roles(userIDs: batch) {
            case .success(let userRoles):
                for userRole in userRoles {
                    roles[userRole.userID] = userRole.role
                }
            case .failure(let error):
                MXLog.error("Failed loading the platform roles: \(error)")
                requested.subtract(batch)
            }
        }
    }
}
