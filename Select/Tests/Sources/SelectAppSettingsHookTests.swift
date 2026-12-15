//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Foundation
import Testing

struct SelectAppSettingsHookTests {
    @Test
    func pointsTheAppAtTheSelectServer() {
        let appSettings = SelectAppSettingsHook(serverName: "select.test").configure(.volatile())
        
        #expect(appSettings.pushGatewayBaseURL == URL(string: "https://push.select.test"))
        #expect(appSettings.accountProviders == [.managed(serverName: "select.test", baseURL: "https://matrix.select.test")])
        #expect(!appSettings.allowOtherAccountProviders)
        #expect(appSettings.knockingEnabled)
    }
    
    @Test
    func debugBuildsUseTheTestServer() {
        #expect(InfoPlistReader.main.selectServerName == "select.test")
    }
    
    @Test
    func setUpRegistersTheSettingsHook() {
        defer {
            ScreenViewHooks.reset()
            TimelineItemViewHooks.reset()
            SelectTheme.reset()
        }
        let appHooks = AppHooks()
        
        appHooks.setUp()
        
        #expect(appHooks.appSettingsHook is SelectAppSettingsHook)
    }
}
