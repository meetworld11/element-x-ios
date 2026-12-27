//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// The voice messages the user has listened to on this iPhone: Matrix has nothing to tell it.
@Observable final class SelectPlayedVoices {
    static let suiteName = "io.select.played-voices"
    static let shared = if ProcessInfo.isRunningTests {
        // The mark would depend on when the simulator first ran the app.
        SelectPlayedVoices(userDefaults: UserDefaults(suiteName: "\(suiteName).tests") ?? .standard, start: .distantFuture)
    } else {
        SelectPlayedVoices(userDefaults: UserDefaults(suiteName: suiteName) ?? .standard)
    }
    
    /// Enough for the ones still in sight.
    static let maxCount = 2000
    
    private static let eventIDsKey = "eventIDs"
    private static let startKey = "start"
    
    private var eventIDs: [String]
    /// The messages from before the first launch that keeps this are never marked: nobody knows about them.
    @ObservationIgnored private let start: Date
    @ObservationIgnored private let userDefaults: UserDefaults
    
    /// - Parameters:
    ///   - userDefaults: Keeps the played messages and the start.
    ///   - now: The start, unless there is one already.
    ///   - start: A fixed start for tests and previews.
    init(userDefaults: UserDefaults, now: Date = .now, start: Date? = nil) {
        self.userDefaults = userDefaults
        eventIDs = userDefaults.stringArray(forKey: Self.eventIDsKey) ?? []
        if let start {
            self.start = start
        } else if let start = userDefaults.object(forKey: Self.startKey) as? Date {
            self.start = start
        } else {
            self.start = now
            userDefaults.set(now, forKey: Self.startKey)
        }
    }
    
    func isUnplayed(_ eventID: String?, sentAt date: Date) -> Bool {
        guard let eventID, date > start else { return false }
        return !eventIDs.contains(eventID)
    }
    
    func insert(_ eventID: String) {
        guard !eventIDs.contains(eventID) else { return }
        eventIDs = Array((eventIDs + [eventID]).suffix(Self.maxCount))
        userDefaults.set(eventIDs, forKey: Self.eventIDsKey)
    }
}
