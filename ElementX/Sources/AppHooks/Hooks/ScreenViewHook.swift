//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI
import Synchronization

/// Lets a downstream build replace the view a screen coordinator presents, keeping the upstream view model.
nonisolated protocol ScreenViewHookProtocol: Sendable {
    /// The view to present instead of `original`, or `nil` to keep it.
    @MainActor func view(for original: any View) -> AnyView?
}

struct DefaultScreenViewHook: ScreenViewHookProtocol {
    func view(for original: any View) -> AnyView? {
        nil
    }
}

/// The process-wide screen view hook, read by `View.screenOverridable()`.
///
/// It is global rather than an `AppHooks` property because screen coordinators don't receive `AppHooks`.
nonisolated enum ScreenViewHooks {
    private struct State {
        var hook: any ScreenViewHookProtocol = DefaultScreenViewHook()
        /// Screens that must be replaced; in debug builds a missing replacement asserts.
        var expectedTypes: Set<ObjectIdentifier> = []
    }
    
    private static let storage = Mutex(State())
    
    static var hook: any ScreenViewHookProtocol {
        storage.withLock { $0.hook }
    }
    
    static func register(_ hook: any ScreenViewHookProtocol, expecting expectedTypes: [any View.Type]) {
        storage.withLock { state in
            state.hook = hook
            state.expectedTypes = Set(expectedTypes.map(ObjectIdentifier.init))
        }
    }
    
    static func reset() {
        storage.withLock { $0 = State() }
    }
    
    static func isExpected(_ type: any View.Type) -> Bool {
        storage.withLock { $0.expectedTypes.contains(ObjectIdentifier(type)) }
    }
}

extension View {
    /// Wraps the screen for `toPresentable()`, swapping in the replacement registered with `ScreenViewHooks`.
    func screenOverridable() -> AnyView {
        if let replacement = ScreenViewHooks.hook.view(for: self) {
            return replacement
        }
        
        #if DEBUG
        if ScreenViewHooks.isExpected(Self.self) {
            assertionFailure("Expected a replacement for \(Self.self), but the screen view hook returned nil.")
        }
        #endif
        
        return AnyView(self)
    }
}
