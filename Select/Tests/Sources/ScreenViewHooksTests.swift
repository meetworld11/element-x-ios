//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
@testable import ElementX
import SwiftUI
import Testing

final class ScreenViewHooksTests {
    init() {
        SelectHooks.reset()
    }
    
    isolated deinit {
        SelectHooks.reset()
    }
    
    @Test("Without a registered hook the original view stays")
    func defaultHook() {
        #expect(ScreenViewHooks.hook.view(for: Text("Upstream")) == nil)
        #expect(!ScreenViewHooks.isExpected(Text.self))
    }
    
    @Test("A registered hook replaces only its views")
    func registeredHook() {
        ScreenViewHooks.register(ReplacingHook(), expecting: [Text.self])
        
        #expect(ScreenViewHooks.hook.view(for: Text("Upstream")) != nil)
        #expect(ScreenViewHooks.hook.view(for: Color.red) == nil)
        #expect(ScreenViewHooks.isExpected(Text.self))
    }
    
    @Test("Resetting brings the default hook back")
    func reset() {
        ScreenViewHooks.register(ReplacingHook(), expecting: [Text.self])
        
        ScreenViewHooks.reset()
        
        #expect(ScreenViewHooks.hook.view(for: Text("Upstream")) == nil)
        #expect(!ScreenViewHooks.isExpected(Text.self))
    }
    
    @Test("Select replaces every screen of replaced-views.yml")
    func expectedScreens() {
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
    
    @Test("`setUp()` registers the Select screen hook")
    func setUp() {
        AppHooks().setUp()
        
        #expect(ScreenViewHooks.hook is SelectScreenViewHook)
        #expect(ScreenViewHooks.isExpected(HomeScreen.self))
    }
    
    @Test("The models of a screen are made once, however often the navigation asks for the screen")
    func modelOwner() async throws {
        var madeCount = 0
        let shown = CurrentValueSubject<[String: ObjectIdentifier], Never>([:])
        func makeScreen(_ title: String) -> AnyView {
            AnyView(SelectModelOwner {
                madeCount += 1
                return SelectRuntime()
            } content: { model in
                shown.value[title] = ObjectIdentifier(model)
                return Text(title)
            })
        }
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
        let controller = UIHostingController(rootView: makeScreen("First"))
        #expect(madeCount == 0)
        
        let first = deferFulfillment(shown) { $0["First"] != nil }
        window.rootViewController = controller
        window.isHidden = false
        try await first.fulfill()
        
        let second = deferFulfillment(shown) { $0["Second"] != nil }
        controller.rootView = makeScreen("Second")
        try await second.fulfill()
        
        #expect(madeCount == 1)
        #expect(shown.value["Second"] == shown.value["First"])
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
