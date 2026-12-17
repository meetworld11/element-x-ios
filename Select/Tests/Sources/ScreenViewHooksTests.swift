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
        TimelineItemViewHooks.reset()
        
        #expect(ScreenViewHooks.hook.view(for: Text("Upstream")) == nil)
        #expect(!ScreenViewHooks.isExpected(Text.self))
    }
    
    @Test
    func registeredHookReplacesTheView() {
        defer { ScreenViewHooks.reset()
            TimelineItemViewHooks.reset()
        }
        
        ScreenViewHooks.register(ReplacingHook(), expecting: [Text.self])
        
        #expect(ScreenViewHooks.hook.view(for: Text("Upstream")) != nil)
        #expect(ScreenViewHooks.hook.view(for: Color.red) == nil)
        #expect(ScreenViewHooks.isExpected(Text.self))
    }
    
    @Test
    func resetRestoresTheDefault() {
        ScreenViewHooks.register(ReplacingHook(), expecting: [Text.self])
        
        ScreenViewHooks.reset()
        TimelineItemViewHooks.reset()
        
        #expect(ScreenViewHooks.hook.view(for: Text("Upstream")) == nil)
        #expect(!ScreenViewHooks.isExpected(Text.self))
    }
    
    @Test
    func selectHookReplacesEveryExpectedScreen() {
        let hook = makeSelectHook()
        
        for type in SelectReplacedViews.expectedTypes {
            #expect(hook.replacements[ObjectIdentifier(type)] != nil, "No Select replacement for \(type)")
        }
    }
    
    @Test("The upstream signed-out screen shows Select's «Сеанс завершён»")
    func remoteLogoutReplacement() {
        let hook = makeSelectHook()
        let viewModel = RemoteLogoutScreenViewModel(userSessionDetails: .init(userProfile: .mockAlice, unreadCount: 0, mediaProvider: MediaProviderMock(.init())))
        
        #expect(hook.view(for: RemoteLogoutScreen(context: viewModel.context)) != nil)
        #expect(hook.view(for: Text("Upstream")) == nil)
    }
    
    @Test
    func setUpRegistersTheSelectScreenHook() {
        defer { ScreenViewHooks.reset()
            TimelineItemViewHooks.reset()
        }
        
        AppHooks().setUp()
        
        #expect(ScreenViewHooks.hook is SelectScreenViewHook)
        #expect(ScreenViewHooks.isExpected(HomeScreen.self))
    }
    
    // MARK: - Helpers
    
    private func makeSelectHook() -> SelectScreenViewHook {
        SelectScreenViewHook(runtime: SelectRuntime(), links: SelectLinks(serverName: "select.test"),
                             contactsStore: SelectFixedContactsStore(access: .notDetermined),
                             pendingContactsAccess: SelectPendingContactsAccess(suiteName: "select.hooks.tests.contacts-access"))
    }
}

private struct ReplacingHook: ScreenViewHookProtocol {
    func view(for original: any View) -> AnyView? {
        original is Text ? AnyView(Text("Select")) : nil
    }
}
