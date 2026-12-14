//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import SwiftUI
import Testing

struct ScreenViewHooksTests {
    @Test
    func defaultHookKeepsTheOriginalView() {
        ScreenViewHooks.reset()
        
        #expect(ScreenViewHooks.hook.view(for: Text("Upstream")) == nil)
        #expect(!ScreenViewHooks.isExpected(Text.self))
    }
    
    @Test
    func registeredHookReplacesTheView() {
        defer { ScreenViewHooks.reset() }
        
        ScreenViewHooks.register(ReplacingHook(), expecting: [Text.self])
        
        #expect(ScreenViewHooks.hook.view(for: Text("Upstream")) != nil)
        #expect(ScreenViewHooks.hook.view(for: Color.red) == nil)
        #expect(ScreenViewHooks.isExpected(Text.self))
    }
    
    @Test
    func resetRestoresTheDefault() {
        ScreenViewHooks.register(ReplacingHook(), expecting: [Text.self])
        
        ScreenViewHooks.reset()
        
        #expect(ScreenViewHooks.hook.view(for: Text("Upstream")) == nil)
        #expect(!ScreenViewHooks.isExpected(Text.self))
    }
    
    @Test
    func selectHookReplacesEveryExpectedScreen() {
        let hook = SelectScreenViewHook(runtime: SelectRuntime())
        
        for type in SelectReplacedViews.expectedTypes {
            #expect(hook.replacements[ObjectIdentifier(type)] != nil, "No Select replacement for \(type)")
        }
    }
    
    @Test
    func setUpRegistersTheSelectScreenHook() {
        defer { ScreenViewHooks.reset() }
        
        AppHooks().setUp()
        
        #expect(ScreenViewHooks.hook is SelectScreenViewHook)
        #expect(ScreenViewHooks.isExpected(HomeScreen.self))
    }
}

private struct ReplacingHook: ScreenViewHookProtocol {
    func view(for original: any View) -> AnyView? {
        original is Text ? AnyView(Text("Select")) : nil
    }
}
