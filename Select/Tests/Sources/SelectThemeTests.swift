//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Compound
@testable import ElementX
import SwiftUI
import Testing

struct SelectThemeTests {
    @Test
    func applyReplacesTheCompoundColors() {
        defer { SelectTheme.reset() }
        
        SelectTheme.apply()
        
        #expect(Color.compound.textPrimary == Color("Select/textPrimary"))
        #expect(Color.compound.bgActionPrimaryRest == Color("Select/accent"))
        #expect(UIColor.compound.bgCanvasDefault == UIColor(named: "Select/bgScreen"))
    }
    
    @Test
    func resetRestoresTheCompoundColors() {
        SelectTheme.apply()
        
        SelectTheme.reset()
        
        #expect(Color.compound.textPrimary == CompoundColorTokens().textPrimary)
        #expect(UIColor.compound.bgCanvasDefault == CompoundUIColorTokens().bgCanvasDefault)
    }
    
    @Test
    func everyOverrideUsesASelectColor() {
        for override in SelectTheme.overrides {
            #expect(UIColor(named: "Select/\(override.selectColor)") != nil, "\(override.selectColor)")
        }
    }
    
    @Test
    func setUpAppliesTheTheme() {
        defer {
            ScreenViewHooks.reset()
            TimelineItemViewHooks.reset()
            SelectTheme.reset()
        }
        
        AppHooks().setUp()
        
        #expect(Color.compound.textSecondary == Color("Select/textSecondary"))
    }
}
