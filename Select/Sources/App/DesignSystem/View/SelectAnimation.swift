//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

extension View {
    /// The motion of whatever appears, hides or moves in Select when `value` changes; none with Reduce Motion and in tests.
    func selectAnimation(_ value: some Equatable) -> some View {
        modifier(SelectAnimationModifier(value: value))
    }
}

extension Animation {
    /// As soft as the sheets, a little faster.
    static let select = Animation.smooth(duration: 0.3)
}

extension AnyTransition {
    /// A button or a mark that grows in place.
    static let selectPop = AnyTransition.scale(scale: 0.6).combined(with: .opacity)
    /// A panel that opens over the composer.
    static let selectPanel = AnyTransition.scale(scale: 0.92, anchor: .bottomLeading).combined(with: .opacity)
    /// A banner or a header that slides from under the top edge.
    static let selectTop = AnyTransition.move(edge: .top).combined(with: .opacity)
}

/// Changes the state with the Select motion, for changes that no single value describes.
func withSelectAnimation(_ change: () -> Void) {
    withElementAnimation(.select, change)
}

private struct SelectAnimationModifier<Value: Equatable>: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let value: Value
    
    func body(content: Content) -> some View {
        content.animation(reduceMotion || ProcessInfo.isRunningTests ? nil : .select, value: value)
    }
}
