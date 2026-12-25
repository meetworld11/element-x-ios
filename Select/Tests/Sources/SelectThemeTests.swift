//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Compound
@testable import ElementX
import SwiftUI
import Testing

final class SelectThemeTests {
    init() {
        SelectHooks.reset()
    }
    
    isolated deinit {
        SelectHooks.reset()
    }
    
    @Test("Applying the theme replaces the Compound colours")
    func apply() {
        SelectTheme.apply()
        
        #expect(Color.compound.textPrimary == Color("Select/textPrimary"))
        #expect(Color.compound.bgActionPrimaryRest == Color("Select/accent"))
        #expect(UIColor.compound.bgSubtlePrimary == UIColor(named: "Select/bgInput"))
    }
    
    @Test("The UIKit canvas is the screen's background, and the timeline's where the trait is set", arguments: [UIUserInterfaceStyle.light, .dark])
    func canvasColor(style: UIUserInterfaceStyle) {
        let screen = UITraitCollection(userInterfaceStyle: style)
        let timeline = screen.modifyingTraits { $0[SelectTimelineBackgroundTrait.self] = true }
        
        SelectTheme.apply()
        
        let color = UIColor.compound.bgCanvasDefault
        #expect(color.resolvedColor(with: screen) == UIColor(named: "Select/bgScreen")?.resolvedColor(with: screen))
        #expect(color.resolvedColor(with: timeline) == UIColor(named: "Select/bgTimeline")?.resolvedColor(with: timeline))
    }
    
    @Test("The windows' tint is the accent, the labels of upstream buttons stay dark")
    func tint() {
        SelectTheme.apply()
        
        #expect(UIColor.compound.textActionPrimary == UIColor(named: "Select/accent"))
        #expect(Color.compound.textActionPrimary == Color("Select/textPrimary"))
    }
    
    @Test("Resetting brings the Compound colours back")
    func reset() {
        SelectTheme.apply()
        
        SelectTheme.reset()
        
        #expect(Color.compound.textPrimary == CompoundColorTokens().textPrimary)
        #expect(UIColor.compound.bgCanvasDefault == CompoundUIColorTokens().bgCanvasDefault)
        #expect(UIColor.compound.textActionPrimary == CompoundUIColorTokens().textActionPrimary)
    }
    
    @Test("Every override has its colour in the asset catalogue")
    func overrideColors() {
        for override in SelectTheme.overrides {
            #expect(UIColor(named: "Select/\(override.selectColor)") != nil, "\(override.selectColor)")
        }
    }
    
    @Test("`setUp()` applies the theme")
    func setUp() {
        AppHooks().setUp()
        
        #expect(Color.compound.textSecondary == Color("Select/textSecondary"))
    }
}
