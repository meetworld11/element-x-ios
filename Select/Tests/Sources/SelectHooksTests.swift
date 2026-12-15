//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Testing

struct SelectHooksTests {
    @Test
    func setUpIsTheProtocolWitness() {
        defer {
            ScreenViewHooks.reset()
            TimelineItemViewHooks.reset()
            SelectTheme.reset()
        }
        let appHooks = AppHooks()
        
        (appHooks as any AppHooksProtocol).setUp()
        
        #expect(appHooks.rootFlowHook is SelectRootFlowHook)
    }
    
    @Test
    func registeringTwiceKeepsTheLatestDependencies() throws {
        let appHooks = AppHooks()
        let firstRuntime = SelectRuntime()
        let secondRuntime = SelectRuntime()
        
        SelectHooks.register(on: appHooks, dependencies: .init(runtime: firstRuntime, serverName: "select.test", apiClientFactory: .mock(SelectAPIClientMock(.existingUser))))
        SelectHooks.register(on: appHooks, dependencies: .init(runtime: secondRuntime, serverName: "select.test", apiClientFactory: .mock(SelectAPIClientMock(.existingUser))))
        
        let hook = try #require(appHooks.rootFlowHook as? SelectRootFlowHook)
        #expect(hook.runtime === secondRuntime)
    }
}
