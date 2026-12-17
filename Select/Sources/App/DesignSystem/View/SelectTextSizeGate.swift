//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Shows its content only at the accessibility text sizes, or only at the regular ones: buttons pinned at the bottom of a screen
/// take half of it at the accessibility sizes, so there they scroll with the content.
///
/// A view of its own, because a screen outside a navigation stack can keep the text size it was created with.
struct SelectTextSizeGate<Content: View>: View {
    enum Sizes {
        case regular
        case accessibility
    }
    
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    private let sizes: Sizes
    private let content: Content
    
    init(_ sizes: Sizes, @ViewBuilder content: () -> Content) {
        self.sizes = sizes
        self.content = content()
    }
    
    var body: some View {
        if dynamicTypeSize.isAccessibilitySize == (sizes == .accessibility) {
            content
        }
    }
}
