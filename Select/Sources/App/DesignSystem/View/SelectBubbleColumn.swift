//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The quote over the content of a bubble: as wide as the widest of them, and the quote fills that width.
nonisolated struct SelectBubbleColumn: Layout {
    let spacing: CGFloat
    
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = width(of: subviews, maxWidth: proposal.width)
        let heights = subviews.map { $0.sizeThatFits(.init(width: width, height: nil)).height }
        return CGSize(width: width, height: heights.reduce(0, +) + spacing * CGFloat(max(subviews.count - 1, 0)))
    }
    
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for subview in subviews {
            let proposal = ProposedViewSize(width: bounds.width, height: nil)
            subview.place(at: CGPoint(x: bounds.minX, y: y), proposal: proposal)
            y += subview.sizeThatFits(proposal).height + spacing
        }
    }
    
    /// The content is the last and says how much of the limit it needs; a quote before it, which would take it all,
    /// asks for its text in one line.
    private func width(of subviews: Subviews, maxWidth: CGFloat?) -> CGFloat {
        guard let content = subviews.last else { return 0 }
        let maxWidth = maxWidth ?? .infinity
        let contentWidth = content.sizeThatFits(.init(width: maxWidth, height: nil)).width
        let quoteWidths = subviews.dropLast().map { min($0.sizeThatFits(.unspecified).width, maxWidth) }
        return quoteWidths.reduce(contentWidth, max)
    }
}
