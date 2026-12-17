//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A text with the first match of a search query on a rounded mark (Figma «Чаты: результаты поиска» 1:4643).
struct SelectHighlightedText: View {
    let text: String
    let highlight: String?
    
    var body: some View {
        if let highlight, let match = Self.match(of: highlight, in: text) {
            Text("\(String(text[..<match.lowerBound]))\(Text(String(text[match])).customAttribute(HighlightAttribute()))\(String(text[match.upperBound...]))")
                .textRenderer(HighlightRenderer())
        } else {
            Text(text)
        }
    }
    
    static func match(of highlight: String, in text: String) -> Range<String.Index>? {
        text.range(of: highlight, options: [.caseInsensitive, .diacriticInsensitive])
    }
}

private struct HighlightAttribute: TextAttribute { }

/// Draws the marks under the text: a background of an attributed string can't be rounded.
private struct HighlightRenderer: TextRenderer {
    var displayPadding: EdgeInsets {
        EdgeInsets(top: 0, leading: Spacing.s3, bottom: 0, trailing: Spacing.s3)
    }
    
    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        for line in layout {
            for run in line where run[HighlightAttribute.self] != nil {
                let mark = run.typographicBounds.rect.insetBy(dx: -Spacing.s3, dy: 0)
                context.fill(Capsule(style: .circular).path(in: mark), with: .color(.select.bgWarning))
            }
            for run in line {
                context.draw(run)
            }
        }
    }
}

// MARK: - Previews

struct SelectHighlightedText_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(alignment: .leading, spacing: Spacing.s12) {
            SelectHighlightedText(text: "Ужины в центре", highlight: "ужин")
            SelectHighlightedText(text: "Москва — общий чат", highlight: "чат")
            SelectHighlightedText(text: "Анна Смирнова", highlight: "ужин")
        }
        .font(.select.bodyEmphasis)
        .foregroundStyle(.select.textPrimary)
        .padding(Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
