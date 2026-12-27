//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Foundation
import Testing

struct SelectPlayedVoicesTests {
    private let userDefaults: UserDefaults
    private let start = Date(timeIntervalSince1970: 1000)
    
    init() throws {
        let suiteName = "SelectPlayedVoicesTests"
        userDefaults = try #require(UserDefaults(suiteName: suiteName))
        userDefaults.removePersistentDomain(forName: suiteName)
    }
    
    @Test("A new voice message is marked until it's played, also after a relaunch")
    func play() {
        let voices = SelectPlayedVoices(userDefaults: userDefaults, now: start)
        #expect(voices.isUnplayed("$voice", sentAt: start + 1))
        
        voices.insert("$voice")
        
        #expect(!voices.isUnplayed("$voice", sentAt: start + 1))
        let relaunched = SelectPlayedVoices(userDefaults: userDefaults, now: start + 100)
        #expect(!relaunched.isUnplayed("$voice", sentAt: start + 1))
        #expect(relaunched.isUnplayed("$other", sentAt: start + 1), "The start is the first launch's")
    }
    
    @Test("Messages from before the first launch and ones without an event aren't marked")
    func unknown() {
        let voices = SelectPlayedVoices(userDefaults: userDefaults, now: start)
        
        #expect(!voices.isUnplayed("$old", sentAt: start - 1))
        #expect(!voices.isUnplayed(nil, sentAt: start + 1))
    }
}
