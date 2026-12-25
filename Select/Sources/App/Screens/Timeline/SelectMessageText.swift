//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Prepares a message's text for SwiftUI's `Text`.
enum SelectMessageText {
    /// Stands for an attachment, e.g. the pill of a mention; `Text` leaves it blank.
    private static let attachment: Character = "\u{FFFC}"
    
    /// The text with the pills replaced by names, which keep their links.
    static func replacingPills(in text: AttributedString, name: (AttributedString) -> String) -> AttributedString {
        guard text.characters.contains(attachment) else { return text }
        return text.runs.reduce(into: AttributedString()) { result, run in
            var part = AttributedString(text[run.range])
            if part.characters.contains(attachment) {
                part = AttributedString(name(part))
                part.link = run.link
            }
            result.append(part)
        }
    }
    
    /// Other clients' bold, italic, code, underlined and crossed out text. Upstream marks it with UIKit fonts
    /// of a fixed size; as intents it follows the font of the view and the text size.
    static func styled(_ text: AttributedString) -> AttributedString {
        var styled = text
        for run in text.runs {
            if let traits = run.uiKit.font?.fontDescriptor.symbolicTraits {
                let intents: [(UIFontDescriptor.SymbolicTraits, InlinePresentationIntent)] = [(.traitBold, .stronglyEmphasized),
                                                                                              (.traitItalic, .emphasized),
                                                                                              (.traitMonoSpace, .code)]
                let intent = InlinePresentationIntent(intents.filter { traits.contains($0.0) }.map(\.1))
                if !intent.isEmpty {
                    styled[run.range].inlinePresentationIntent = intent
                }
                styled[run.range].uiKit.font = nil
            }
            if run.uiKit.underlineStyle != nil {
                styled[run.range].swiftUI.underlineStyle = .single
            }
            if run.uiKit.strikethroughStyle != nil {
                styled[run.range].swiftUI.strikethroughStyle = .single
            }
        }
        return styled
    }
    
    /// The parts between blank lines, shown with the paragraph spacing of the frame (1:6983) instead of an empty line.
    static func paragraphs(of text: AttributedString) -> [AttributedString] {
        var paragraphs: [AttributedString] = []
        var start = text.startIndex
        while let gap = text[start..<text.endIndex].range(of: "\n\n") {
            paragraphs.append(AttributedString(text[start..<gap.lowerBound]))
            start = gap.upperBound
        }
        paragraphs.append(AttributedString(text[start..<text.endIndex]))
        return paragraphs.map(trimmingNewlines).filter { !$0.characters.isEmpty }
    }
    
    /// The links with their visible text, in the order of the text. A link with parts in different styles is one.
    static func links(in paragraphs: [AttributedString]) -> [(title: String, url: URL)] {
        paragraphs.flatMap { paragraph in
            paragraph.runs[\.link].compactMap { url, range in
                url.map { (title: String(paragraph[range].characters), url: $0) }
            }
        }
    }
    
    /// The caption of an attachment, `nil` when there is nothing to read.
    static func caption(_ caption: String?, formatted: AttributedString?) -> AttributedString? {
        guard let caption, !caption.isBlank else { return nil }
        return formatted ?? AttributedString(caption)
    }
    
    private static func trimmingNewlines(_ text: AttributedString) -> AttributedString {
        var text = text
        while text.characters.first == "\n" {
            text.characters.removeFirst()
        }
        while text.characters.last == "\n" {
            text.characters.removeLast()
        }
        return text
    }
}
