//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

// Every line marked `violation:` must trip the named rule from Select/.swiftlint.yml (checked by test.sh fast).
// The unmarked lines use tokens and must stay clean. Never compiled.
struct TokenViolations: View {
    var body: some View {
        VStack(spacing: 0) {
            Text("Литералы")
                .foregroundStyle(Color(red: 0.1, green: 0.2, blue: 0.3)) // violation: select_literal_color
                .background(Color.white) // violation: select_literal_color
                .tint(.compound.textPrimary) // violation: select_literal_color
                .foregroundStyle(.white) // violation: select_literal_color
                .background(.red) // violation: select_literal_color
                .padding(12) // violation: select_literal_spacing
                .padding(.horizontal, 8) // violation: select_literal_spacing
                .padding(-4) // violation: select_literal_spacing
                .padding(0.5) // violation: select_literal_spacing
                .padding(.init(top: 4, leading: 0, bottom: 0, trailing: 0)) // violation: select_literal_spacing
                .clipShape(RoundedRectangle(cornerRadius: 16)) // violation: select_literal_radius
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: 18)) // violation: select_literal_radius
                .shadow(radius: 4) // violation: select_literal_radius
                .font(.system(size: 17)) // violation: select_literal_font
                .font(.body) // violation: select_literal_font
                .font(.system(.title)) // violation: select_literal_font
                .font(Font.title) // violation: select_literal_font
            HStack(spacing: 4) { } // violation: select_literal_spacing
            Text("Токены")
                .foregroundStyle(.select.textPrimary)
                .background(.select.bgCard)
                .padding(Spacing.s12)
                .padding(.horizontal, 0)
                .clipShape(RoundedRectangle(cornerRadius: Radius.card))
                .font(.select.body)
        }
    }
}
