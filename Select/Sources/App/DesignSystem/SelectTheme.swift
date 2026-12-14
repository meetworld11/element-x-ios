//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Compound
import SwiftUI

/// The Select theme over Compound: upstream screens that Select doesn't replace get the Select colours.
///
/// The mapping is documented in `Select/DesignSystem/compound-mapping.md`. Overrides are global,
/// so tests that apply the theme reset it afterwards.
enum SelectTheme {
    /// A Compound token and the Select colour set (`Select/<name>` in `SelectColors.xcassets`) that replaces it.
    struct Override {
        let token: KeyPath<CompoundColorTokens, Color>
        let uiToken: KeyPath<CompoundUIColorTokens, UIColor> & Sendable
        let selectColor: String
    }
    
    static let overrides: [Override] = [
        .init(token: \.bgCanvasDefault, uiToken: \.bgCanvasDefault, selectColor: "bgScreen"),
        .init(token: \.bgCanvasDefaultLevel1, uiToken: \.bgCanvasDefaultLevel1, selectColor: "bgCard"),
        .init(token: \.bgSubtlePrimary, uiToken: \.bgSubtlePrimary, selectColor: "bgInput"),
        .init(token: \.bgSubtleSecondary, uiToken: \.bgSubtleSecondary, selectColor: "bgSecondary"),
        .init(token: \.bgSubtleSecondaryLevel0, uiToken: \.bgSubtleSecondaryLevel0, selectColor: "bgSecondary"),
        .init(token: \.bgActionPrimaryRest, uiToken: \.bgActionPrimaryRest, selectColor: "accent"),
        .init(token: \.bgActionPrimaryHovered, uiToken: \.bgActionPrimaryHovered, selectColor: "accent"),
        .init(token: \.bgActionPrimaryPressed, uiToken: \.bgActionPrimaryPressed, selectColor: "accent"),
        .init(token: \.bgAccentRest, uiToken: \.bgAccentRest, selectColor: "accent"),
        .init(token: \.bgAccentHovered, uiToken: \.bgAccentHovered, selectColor: "accent"),
        .init(token: \.bgAccentPressed, uiToken: \.bgAccentPressed, selectColor: "accent"),
        .init(token: \.bgCriticalPrimary, uiToken: \.bgCriticalPrimary, selectColor: "danger"),
        .init(token: \.bgCriticalHovered, uiToken: \.bgCriticalHovered, selectColor: "danger"),
        .init(token: \.textPrimary, uiToken: \.textPrimary, selectColor: "textPrimary"),
        .init(token: \.textActionPrimary, uiToken: \.textActionPrimary, selectColor: "textPrimary"),
        .init(token: \.textSecondary, uiToken: \.textSecondary, selectColor: "textSecondary"),
        .init(token: \.textActionAccent, uiToken: \.textActionAccent, selectColor: "accent"),
        .init(token: \.textLinkExternal, uiToken: \.textLinkExternal, selectColor: "accent"),
        .init(token: \.textOnSolidPrimary, uiToken: \.textOnSolidPrimary, selectColor: "textOnAccent"),
        .init(token: \.textCriticalPrimary, uiToken: \.textCriticalPrimary, selectColor: "danger"),
        .init(token: \.iconPrimary, uiToken: \.iconPrimary, selectColor: "textPrimary"),
        .init(token: \.iconSecondary, uiToken: \.iconSecondary, selectColor: "textSecondary"),
        .init(token: \.iconTertiary, uiToken: \.iconTertiary, selectColor: "textSecondary"),
        .init(token: \.iconAccentPrimary, uiToken: \.iconAccentPrimary, selectColor: "accent"),
        .init(token: \.iconAccentTertiary, uiToken: \.iconAccentTertiary, selectColor: "accent"),
        .init(token: \.iconOnSolidPrimary, uiToken: \.iconOnSolidPrimary, selectColor: "textOnAccent"),
        .init(token: \.iconCriticalPrimary, uiToken: \.iconCriticalPrimary, selectColor: "danger"),
        .init(token: \.borderFocused, uiToken: \.borderFocused, selectColor: "accent"),
        .init(token: \.borderInteractiveSecondary, uiToken: \.borderInteractiveSecondary, selectColor: "borderDivider"),
        .init(token: \.borderCriticalPrimary, uiToken: \.borderCriticalPrimary, selectColor: "danger"),
        .init(token: \.separatorPrimary, uiToken: \.separatorPrimary, selectColor: "borderDivider"),
        .init(token: \.separatorSecondary, uiToken: \.separatorSecondary, selectColor: "borderDivider")
    ]
    
    /// Replaces the mapped Compound colours with the Select ones, for SwiftUI and UIKit.
    static func apply() {
        for override in overrides {
            Color.compound.override(override.token, with: Color("Select/\(override.selectColor)"))
            UIColor.compound.override(override.uiToken, with: UIColor(named: "Select/\(override.selectColor)"))
        }
    }
    
    /// Restores the Compound colours.
    static func reset() {
        for override in overrides {
            Color.compound.override(override.token, with: nil)
            UIColor.compound.override(override.uiToken, with: nil)
        }
    }
}
