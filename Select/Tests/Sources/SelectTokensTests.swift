//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import SwiftUI
import Testing

struct SelectTokensTests {
    @Test
    func everyColorTokenResolvesFromTheAssetCatalog() throws {
        let tokens = try loadTokens()
        
        #expect(tokens.count == 20)
        for token in tokens {
            let color = try #require(UIColor(named: "Select/\(token.swift)"), "\(token.swift) is missing from SelectColors.xcassets")
            
            #expect(components(of: color, style: .light) == expectedComponents(hex: token.light, alpha: token.lightAlpha), "\(token.swift) light")
            #expect(components(of: color, style: .dark) == expectedComponents(hex: token.dark, alpha: token.darkAlpha), "\(token.swift) dark")
        }
    }
    
    @Test
    func colorTokensUseTheAssetCatalog() {
        #expect(Color.select.accent == Color("Select/accent"))
        #expect(Color.select.textPrimary == Color("Select/textPrimary"))
    }
    
    @Test
    func sizeTokensMatchFigma() {
        #expect([Spacing.s2, Spacing.s3, Spacing.s4, Spacing.s6, Spacing.s8, Spacing.s10, Spacing.s12, Spacing.s14] == [2, 3, 4, 6, 8, 10, 12, 14])
        #expect([Spacing.s16, Spacing.s20, Spacing.s24, Spacing.s32] == [16, 20, 24, 32])
        #expect([Radius.card, Radius.button, Radius.buttonCompact, Radius.input, Radius.inputCompact, Radius.avatar, Radius.avatarSmall] == [24, 24, 20, 24, 20, 24, 16])
        #expect([Radius.bubble, Radius.bubbleTail, Radius.sheet, Radius.segmentTrack, Radius.segmentThumb, Radius.full] == [24, 14, 24, 20, 16, 999])
    }
    
    @Test
    func textStylesScaleWithDynamicType() {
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
    
    private func expectedComponents(hex: String, alpha: Double?) -> [Int] {
        let value = Int(hex.dropFirst(), radix: 16) ?? -1
        return [value >> 16 & 0xFF, value >> 8 & 0xFF, value & 0xFF, Int(((alpha ?? 1) * 255).rounded())]
    }
}
