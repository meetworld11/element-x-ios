//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import SwiftUI
import Testing

struct SelectTimelineItemViewHookTests {
    @Test("Registering Select replaces the upstream item views; reset gives them back")
    func registration() {
        defer { TimelineItemViewHooks.reset() }
        #expect(TimelineItemViewHooks.hook is DefaultTimelineItemViewHook)
        
        SelectHooks.register(on: AppHooks(), dependencies: .init(runtime: SelectRuntime(), serverName: "select.test",
                                                                 apiClientFactory: .mock(SelectAPIClientMock(.existingUser))))
        #expect(TimelineItemViewHooks.hook is SelectTimelineItemViewHook)
        ScreenViewHooks.reset()
    }
}
