//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Puts its subviews in a row and continues on the next line when they don't fit: the reactions under a message.
nonisolated struct SelectFlowLayout: Layout {
    let spacing: CGFloat
    var alignment = HorizontalAlignment.leading
    
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let lines = lines(of: subviews, maxWidth: proposal.width ?? .infinity)
        return CGSize(width: lines.map(\.width).max() ?? 0,
                      height: lines.map(\.height).reduce(0, +) + spacing * CGFloat(max(lines.count - 1, 0)))
    }
    
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for line in lines(of: subviews, maxWidth: bounds.width) {
            var x = alignment == .trailing ? bounds.maxX - line.width : bounds.minX
            for index in line.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y + (line.height - size.height) / 2), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += line.height + spacing
        }
    }
    
    private struct Line {
        var indices: [Int]
        var width: CGFloat
        var height: CGFloat
    }
    
    private func lines(of subviews: Subviews, maxWidth: CGFloat) -> [Line] {
        var lines: [Line] = []
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            // Half a point of tolerance: the width comes back rounded from the first pass.
            if let last = lines.last, last.width + spacing + size.width <= maxWidth + 0.5 {
                lines[lines.count - 1] = Line(indices: last.indices + [index], width: last.width + spacing + size.width, height: max(last.height, size.height))
            } else {
                lines.append(Line(indices: [index], width: size.width, height: size.height))
            }
        }
        return lines
    }
}

// MARK: - Previews

struct SelectFlowLayout_Previews: PreviewProvider, TestablePreview {
    static let emojis = ["👍", "😍", "😂", "🔥", "❤️", "👏", "🎉"]
    
    static var previews: some View {
        VStack(spacing: Spacing.s24) {
            SelectFlowLayout(spacing: Spacing.s8) { pills }
                .frame(width: 280, alignment: .leading)
            SelectFlowLayout(spacing: Spacing.s8, alignment: .trailing) { pills }
                .frame(width: 280, alignment: .trailing)
        }
        .padding(Spacing.s16)
        .background(Color.select.bgTimeline)
        .previewLayout(.sizeThatFits)
    }
    
    private static var pills: some View {
        ForEach(emojis, id: \.self) { SelectReactionPill(emoji: $0, count: 4) }
    }
}
