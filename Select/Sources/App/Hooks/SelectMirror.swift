//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Reads a stored property of an upstream view that upstream keeps `private`, so the replacement doesn't need
/// an upstream edit beyond the hook call. A renamed property returns `nil` and the screen falls back to upstream;
/// `SelectRoomScreenReplacementTests` catches that at the next sync.
enum SelectMirror {
    static func property<Value>(_ label: String, of value: Any, as type: Value.Type = Value.self) -> Value? {
        Mirror(reflecting: value).children.first { $0.label == label }?.value as? Value
    }
    
    /// The object behind an `@ObservedObject private var name`.
    static func observedObject<Object: ObservableObject>(_ name: String, of value: Any, as type: Object.Type = Object.self) -> Object? {
        property("_\(name)", of: value, as: ObservedObject<Object>.self)?.wrappedValue
    }
}
