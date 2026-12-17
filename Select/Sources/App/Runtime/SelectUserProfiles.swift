//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Observation

/// The names and photos of people the backend gives only by user ID or nick, from their Matrix profiles: asked once
/// per session and kept for every screen.
@Observable
final class SelectUserProfiles {
    /// How many profiles load at the same time: Matrix has no request for several.
    static let batchLimit = 10
    
    private var profiles: [String: UserProfile]
    @ObservationIgnored private var requested: Set<String>
    @ObservationIgnored private let clientProxy: ClientProxyProtocol?
    
    /// `profiles` are known from the start, for previews.
    init(clientProxy: ClientProxyProtocol? = nil, profiles: [UserProfile] = []) {
        self.clientProxy = clientProxy
        self.profiles = Dictionary(profiles.map { ($0.id, $0) }) { first, _ in first }
        requested = Set(profiles.map(\.id))
    }
    
    /// The person's name; `nil` until it loads and when there is none, so the caller shows the nick.
    func name(of userID: String) -> String? {
        guard let name = profiles[userID]?.displayName?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty else { return nil }
        return name
    }
    
    func avatarURL(of userID: String) -> URL? {
        profiles[userID]?.avatarURL
    }
    
    /// Loads the profiles not asked for yet. A failure is asked again next time.
    func load(_ userIDs: [String]) async {
        let newUserIDs = userIDs.filter { requested.insert($0).inserted }
        for start in stride(from: 0, to: newUserIDs.count, by: Self.batchLimit) {
            await withTaskGroup(of: Void.self) { group in
                for userID in newUserIDs[start..<min(start + Self.batchLimit, newUserIDs.count)] {
                    group.addTask {
                        await self.loadProfile(of: userID)
                    }
                }
            }
        }
    }
    
    /// The client proxy isn't `Sendable`: this keeps it on the main actor while the requests run in parallel.
    private func loadProfile(of userID: String) async {
        if case let .success(profile)? = await clientProxy?.profile(for: userID) {
            profiles[userID] = profile
        } else {
            requested.remove(userID)
        }
    }
}
