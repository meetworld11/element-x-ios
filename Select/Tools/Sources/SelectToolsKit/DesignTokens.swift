//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// The Select design tokens exported from Figma: `Select/DesignSystem/tokens.json`.
public struct DesignTokens: Decodable, Sendable {
    public struct ColorToken: Decodable, Sendable {
        public let figma: String
        public let swift: String
        public let description: String
        public let light: String
        public let lightAlpha: Double?
        public let dark: String
        public let darkAlpha: Double?
        /// Why the value isn't final yet; `nil` once the designer confirmed it.
        public let provisional: String?
    }
    
    public struct SizeToken: Decodable, Sendable {
        public let figma: String
        public let swift: String
        public let value: Double
    }
    
    public struct TextStyleToken: Decodable, Sendable {
        public let figma: String
        public let swift: String
        public let size: Double
        public let weight: String
        /// The SwiftUI `Font.TextStyle` the style scales with.
        public let textStyle: String
    }
    
    public struct ShadowToken: Decodable, Sendable {
        public struct Layer: Decodable, Sendable {
            public let color: String
            public let alpha: Double
            public let x: Double
            public let y: Double
            /// The Figma blur radius; SwiftUI's shadow radius is half of it.
            public let blur: Double
        }
        
        public let figma: String
        public let swift: String
        public let layers: [Layer]
    }
    
    public enum TokenError: Error, CustomStringConvertible {
        case invalidHex(String)
        case unknownTextStyle(String)
        case unknownWeight(String)
        
        public var description: String {
            switch self {
            case .invalidHex(let value): "Неверный цвет \(value): нужен #RRGGBB"
            case .unknownTextStyle(let value): "Неизвестный textStyle \(value)"
            case .unknownWeight(let value): "Неизвестный weight \(value)"
            }
        }
    }
    
    public let colors: [ColorToken]
    public let spacing: [SizeToken]
    public let radii: [SizeToken]
    public let textStyles: [TextStyleToken]
    public let shadows: [ShadowToken]
    
    /// The asset catalog folder that namespaces the colour sets.
    public static let colorNamespace = "Select"
    
    private static let textStyles: Set = ["largeTitle", "title", "title2", "title3", "headline", "subheadline", "body", "callout", "footnote", "caption", "caption2"]
    private static let weights: Set = ["regular", "medium", "semibold", "bold", "heavy"]
    
    public static func load(from url: URL) throws -> DesignTokens {
        try JSONDecoder().decode(DesignTokens.self, from: Data(contentsOf: url))
    }
    
    /// Every generated file, keyed by its path relative to the output directory.
    public func generatedFiles(swiftFileName: String, catalogName: String) throws -> [String: String] {
        var files = try [swiftFileName: generatedSwift()]
        files["\(catalogName)/Contents.json"] = Self.catalogContents
        files["\(catalogName)/\(Self.colorNamespace)/Contents.json"] = Self.namespaceContents
        for color in colors {
            files["\(catalogName)/\(Self.colorNamespace)/\(color.swift).colorset/Contents.json"] = try colorSetContents(for: color)
        }
        return files
    }
    
    /// Swift source declaring `Color.select`, `Font.select`, `Spacing`, `Radius` and `SelectShadow`.
    public func generatedSwift() throws -> String {
        let colorLines = colors.map { color in
            var doc = "    /// \(color.description) (`\(color.figma)`)."
            if let provisional = color.provisional {
                doc += "\n    ///\n    /// Provisional: \(provisional)."
            }
            return "\(doc)\n    let \(color.swift) = Color(\"\(Self.colorNamespace)/\(color.swift)\")"
        }
        .joined(separator: "\n")
        
        let fontLines = try textStyles.map { style in
            guard Self.textStyles.contains(style.textStyle) else { throw TokenError.unknownTextStyle(style.textStyle) }
            guard Self.weights.contains(style.weight) else { throw TokenError.unknownWeight(style.weight) }
            return """
                /// \(style.figma): \(Self.number(style.size)) pt \(style.weight), scales with `.\(style.textStyle)`.
                let \(style.swift) = Font.system(.\(style.textStyle), weight: .\(style.weight))
            """
        }
        .joined(separator: "\n")
        
        let shadowLines = try shadows.map { shadow in
            let layers = try shadow.layers.map { layer in
                let (red, green, blue) = try Self.components(of: layer.color)
                return "        SelectShadowLayer(color: Color(.sRGB, red: \(Self.unit(red)), green: \(Self.unit(green)), blue: \(Self.unit(blue)), opacity: \(Self.number(layer.alpha))), "
                    + "radius: \(Self.number(layer.blur / 2)), x: \(Self.number(layer.x)), y: \(Self.number(layer.y)))"
            }
            .joined(separator: ",\n")
            return "    /// \(shadow.figma).\n    static let \(shadow.swift) = [\n\(layers)\n    ]"
        }
        .joined(separator: "\n")
        
        return """
        // Generated by `swift run --package-path Select/Tools generate-tokens` from Select/DesignSystem/tokens.json.
        // DO NOT EDIT
        
        import SwiftUI
        
        extension Color {
            /// The Select colour tokens (Figma «Select / Цвета»).
            static let select = SelectColors()
        }
        
        extension ShapeStyle where Self == Color {
            /// The Select colour tokens (Figma «Select / Цвета»).
            static var select: SelectColors {
                Color.select
            }
        }
        
        /// The Select colour tokens; the light and dark values live in `SelectColors.xcassets`.
        struct SelectColors {
        \(colorLines)
        }
        
        extension Font {
            /// The Select text styles: SF Pro with Dynamic Type (Figma uses Inter as a stand-in).
            static let select = SelectFonts()
        }
        
        /// The Select text styles: SF Pro with Dynamic Type (Figma uses Inter as a stand-in).
        struct SelectFonts {
        \(fontLines)
        }
        
        /// The Select spacing tokens (Figma `space/*`).
        enum Spacing {
        \(sizeLines(spacing))
        }
        
        /// The Select corner radius tokens (Figma `radius/*`).
        enum Radius {
        \(sizeLines(radii))
        }
        
        /// One drop shadow of a Select effect style.
        struct SelectShadowLayer {
            let color: Color
            let radius: CGFloat
            let x: CGFloat
            let y: CGFloat
        }
        
        /// The Select effect styles (Figma `Shadow/*`); SwiftUI has no spread, so it is dropped.
        enum SelectShadow {
        \(shadowLines)
        }
        
        extension View {
            /// Applies every layer of a Select effect style.
            func selectShadow(_ layers: [SelectShadowLayer]) -> some View {
                layers.reduce(AnyView(self)) { view, layer in
                    AnyView(view.shadow(color: layer.color, radius: layer.radius, x: layer.x, y: layer.y))
                }
            }
        }
        
        """
    }
    
    // MARK: - Private
    
    private static let catalogContents = """
    {
      "info" : {
        "author" : "xcode",
        "version" : 1
      }
    }
    
    """
    
    private static let namespaceContents = """
    {
      "info" : {
        "author" : "xcode",
        "version" : 1
      },
      "properties" : {
        "provides-namespace" : true
      }
    }
    
    """
    
    private func sizeLines(_ tokens: [SizeToken]) -> String {
        tokens.map { "    /// `\($0.figma)`.\n    static let \($0.swift): CGFloat = \(Self.number($0.value))" }.joined(separator: "\n")
    }
    
    private func colorSetContents(for color: ColorToken) throws -> String {
        let light = try Self.colorEntry(hex: color.light, alpha: color.lightAlpha ?? 1, isDark: false)
        let dark = try Self.colorEntry(hex: color.dark, alpha: color.darkAlpha ?? 1, isDark: true)
        return """
        {
          "colors" : [
        \(light),
        \(dark)
          ],
          "info" : {
            "author" : "xcode",
            "version" : 1
          }
        }
        
        """
    }
    
    private static func colorEntry(hex: String, alpha: Double, isDark: Bool) throws -> String {
        let (red, green, blue) = try components(of: hex)
        let appearance = isDark ? """
        
              "appearances" : [
                {
                  "appearance" : "luminosity",
                  "value" : "dark"
                }
              ],
        """ : ""
        return """
            {\(appearance)
              "color" : {
                "color-space" : "srgb",
                "components" : {
                  "alpha" : "\(String(format: "%.3f", alpha))",
                  "blue" : "\(hexByte(blue))",
                  "green" : "\(hexByte(green))",
                  "red" : "\(hexByte(red))"
                }
              },
              "idiom" : "universal"
            }
        """
    }
    
    static func components(of hex: String) throws -> (UInt8, UInt8, UInt8) {
        guard hex.count == 7, hex.hasPrefix("#"), let value = UInt32(hex.dropFirst(), radix: 16) else {
            throw TokenError.invalidHex(hex)
        }
        return (UInt8(value >> 16 & 0xFF), UInt8(value >> 8 & 0xFF), UInt8(value & 0xFF))
    }
    
    private static func hexByte(_ value: UInt8) -> String {
        String(format: "0x%02X", value)
    }
    
    private static func unit(_ value: UInt8) -> String {
        String(format: "%.3f", Double(value) / 255)
    }
    
    private static func number(_ value: Double) -> String {
        value == value.rounded() ? String(Int(value)) : String(value)
    }
}
