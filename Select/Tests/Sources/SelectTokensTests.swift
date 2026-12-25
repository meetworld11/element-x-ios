//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import SwiftUI
import Testing

struct SelectTokensTests {
    @Test("Every colour token is in the asset catalogue with its light and dark values")
    func assetCatalog() throws {
        let tokens = try loadTokens()
        
        #expect(tokens.count == 52)
        for token in tokens {
            let color = try #require(UIColor(named: "Select/\(token.swift)"), "\(token.swift) is missing from SelectColors.xcassets")
            
            #expect(components(of: color, style: .light) == expectedComponents(hex: token.light, alpha: token.lightAlpha), "\(token.swift) light")
            #expect(components(of: color, style: .dark) == expectedComponents(hex: token.dark, alpha: token.darkAlpha), "\(token.swift) dark")
        }
    }
    
    @Test("The colours in code come from the asset catalogue")
    func colorsInCode() {
        #expect(Color.select.accent == Color("Select/accent"))
        #expect(Color.select.textPrimary == Color("Select/textPrimary"))
    }
    
    /// The pairs of the bubbles and the marks: the small text needs 4.5, the outline of an empty mark 3 (WCAG 2.2, 1.4.3 and 1.4.11).
    @Test("Text in the bubbles and the empty marks stand out from what's under them, in both themes",
          arguments: [("bubbleOwnSecondary", "bubbleOwn", nil, 4.5),
                      ("bubbleOwnSecondary", "bubbleOwn", "overlayImage", 4.5),
                      ("bubbleOwnAccent", "bubbleOwn", nil, 4.5),
                      ("bubbleOwnDanger", "bubbleOwn", nil, 4.5),
                      ("textSecondary", "bubbleIncoming", nil, 4.5),
                      ("textSecondary", "bubbleIncoming", "textSecondary", 4.5),
                      ("accent", "bubbleIncoming", nil, 4.5),
                      ("accent", "bgTimeline", nil, 4.5),
                      ("textSecondary", "bgTimeline", nil, 4.5),
                      ("textSecondary", "bgScreen", nil, 3.0),
                      ("textSecondary", "bgCard", nil, 3.0),
                      ("textSecondary", "bgSecondary", nil, 3.0)])
    func contrast(foreground: String, background: String, tint: String?, minimum: Double) throws {
        let tokens = try loadTokens()
        let foreground = try #require(tokens.first { $0.swift == foreground })
        let background = try #require(tokens.first { $0.swift == background })
        
        let tint = tokens.first { $0.swift == tint }
        
        for (front, back, tint) in [(foreground.light, background.light, tint?.light), (foreground.dark, background.dark, tint?.dark)] {
            let frontColor = rgb(hex: front)
            // The speed of a voice message is on a 10 % tint.
            let backColor = zip(rgb(hex: tint ?? back), rgb(hex: back)).map { $0 * 0.1 + $1 * 0.9 }
            #expect(contrast(frontColor, backColor) >= minimum, "\(front) on \(back)")
        }
    }
    
    @Test("The spacings and radii are the design's")
    func sizes() {
        #expect([Spacing.s2, Spacing.s3, Spacing.s4, Spacing.s6, Spacing.s8, Spacing.s10, Spacing.s12, Spacing.s14] == [2, 3, 4, 6, 8, 10, 12, 14])
        #expect([Spacing.s16, Spacing.s20, Spacing.s24, Spacing.s32] == [16, 20, 24, 32])
        #expect([Radius.card, Radius.button, Radius.buttonCompact, Radius.input, Radius.inputCompact, Radius.avatar, Radius.avatarSmall] == [24, 24, 20, 24, 20, 24, 16])
        #expect([Radius.bubble, Radius.bubbleTail, Radius.sheet, Radius.segmentTrack, Radius.segmentThumb, Radius.full] == [24, 14, 34, 20, 16, 999])
    }
    
    @Test("The text styles scale with Dynamic Type")
    func textStyles() {
        #expect(Font.select.body == Font.system(.body, weight: .regular))
        #expect(Font.select.titleLarge == Font.system(.largeTitle, weight: .bold))
        #expect(Font.select.titleScreen == Font.system(.title, weight: .bold))
        #expect(Font.select.button == Font.system(.body, weight: .semibold))
        #expect(Font.select.titleSheet == Font.system(.title2, weight: .bold))
        #expect(Font.select.captionMedium == Font.system(.footnote, weight: .medium))
        #expect(Font.select.time == Font.system(.caption, weight: .regular))
    }
    
    // MARK: - Helpers
    
    private struct ColorToken: Decodable {
        let swift: String
        let light: String
        let lightAlpha: Double?
        let dark: String
        let darkAlpha: Double?
    }
    
    private struct Tokens: Decodable {
        let colors: [ColorToken]
    }
    
    /// The simulator reads the source tree directly, so the test compares against the Figma export itself.
    private func loadTokens() throws -> [ColorToken] {
        let url = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../DesignSystem/tokens.json")
        return try JSONDecoder().decode(Tokens.self, from: Data(contentsOf: url)).colors
    }
    
    /// RGBA in 0…255 steps, which is the precision of the Figma export.
    private func components(of color: UIColor, style: UIUserInterfaceStyle) -> [Int] {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        color.resolvedColor(with: UITraitCollection(userInterfaceStyle: style)).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return [red, green, blue, alpha].map { Int(($0 * 255).rounded()) }
    }
    
    private func rgb(hex: String) -> [Double] {
        expectedComponents(hex: hex, alpha: nil).prefix(3).map { Double($0) / 255 }
    }
    
    /// The WCAG contrast ratio of two sRGB colours.
    private func contrast(_ first: [Double], _ second: [Double]) -> Double {
        func luminance(_ color: [Double]) -> Double {
            zip(color, [0.2126, 0.7152, 0.0722]).map { component, weight in
                weight * (component <= 0.04045 ? component / 12.92 : pow((component + 0.055) / 1.055, 2.4))
            }
            .reduce(0, +)
        }
        let luminances = [luminance(first), luminance(second)].sorted()
        return (luminances[1] + 0.05) / (luminances[0] + 0.05)
    }
    
    private func expectedComponents(hex: String, alpha: Double?) -> [Int] {
        let value = Int(hex.dropFirst(), radix: 16) ?? -1
        return [value >> 16 & 0xFF, value >> 8 & 0xFF, value & 0xFF, Int(((alpha ?? 1) * 255).rounded())]
    }
}
