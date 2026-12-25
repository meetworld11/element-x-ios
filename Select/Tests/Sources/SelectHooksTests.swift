//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Testing

final class SelectHooksTests {
    init() {
        SelectHooks.reset()
    }
    
    isolated deinit {
        SelectHooks.reset()
    }
    
    @Test("`setUp()` called through the protocol registers the Select hooks")
    func setUpThroughTheProtocol() {
        let appHooks = AppHooks()
        
        (appHooks as any AppHooksProtocol).setUp()
        
        #expect(appHooks.rootFlowHook is SelectRootFlowHook)
    }
    
    @Test("Registering again replaces the dependencies")
    func registeringTwice() throws {
        let appHooks = AppHooks()
        let firstRuntime = SelectRuntime()
        let secondRuntime = SelectRuntime()
        
        SelectHooks.register(on: appHooks, dependencies: .init(runtime: firstRuntime, serverName: "select.test", apiClientFactory: .mock(SelectAPIClientMock(.existingUser))))
        SelectHooks.register(on: appHooks, dependencies: .init(runtime: secondRuntime, serverName: "select.test", apiClientFactory: .mock(SelectAPIClientMock(.existingUser))))
        
        let hook = try #require(appHooks.rootFlowHook as? SelectRootFlowHook)
        #expect(hook.runtime === secondRuntime)
    }
}

extension SelectHooks {
    /// Gives the registries and the theme that the whole process shares back to upstream.
    static func reset() {
        ScreenViewHooks.reset()
        TimelineItemViewHooks.reset()
        SelectTheme.reset()
    }
}
