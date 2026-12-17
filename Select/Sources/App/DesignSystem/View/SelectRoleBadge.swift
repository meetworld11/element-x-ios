//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The role label next to a name in the timeline, profile and lists (Figma `Role badge`, 2010:20).
struct SelectRoleBadge: View {
    /// Moderator is a role in a group, the others are platform roles.
    enum Role: CaseIterable {
        case admin
        case moderator
        case manager
        case model
    }
    
    let role: Role
    /// Without the role's own colour and wider, as in the profile and the user's card (Figma 1:841, 1:3872).
    var isNeutral = false
    /// The text of the user's card (Figma 1:3872).
    var isLarge = false
    
    var body: some View {
        Text(title)
            .font(isLarge ? .select.bodySecondaryEmphasis : .select.captionEmphasis)
            .foregroundStyle(foreground)
            .lineLimit(1)
            .padding(.horizontal, isNeutral ? Spacing.s12 : Spacing.s6)
            .padding(.vertical, Spacing.s4)
            .background(background, in: Capsule(style: .circular))
            .overlay {
                if role == .moderator, !isNeutral {
                    Capsule(style: .circular).strokeBorder(Color.select.badgeModerator, lineWidth: 1)
                }
            }
            .fixedSize()
    }
    
    private var title: String {
        switch role {
        case .admin: SL10n.commonRoleAdmin
        case .moderator: SL10n.commonRoleModerator
        case .manager: SL10n.commonRoleManager
        case .model: SL10n.commonRoleModel
        }
    }
    
    private var foreground: Color {
        switch role {
        case _ where isNeutral: .select.textPrimary
        case .admin: .select.textOnBadge
        case .moderator: .select.badgeModerator
        case .manager, .model: .select.textPrimary
        }
    }
    
    private var background: Color {
        switch role {
        case _ where isNeutral: .select.bgSecondary
        case .admin: .select.badgeAdmin
        case .moderator: .clear
        case .manager, .model: .select.bgSecondary
        }
    }
}

// MARK: - Previews

struct SelectRoleBadge_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(alignment: .leading, spacing: Spacing.s12) {
            ForEach([false, true], id: \.self) { isNeutral in
                SelectFlowLayout(spacing: Spacing.s12) {
                    ForEach(SelectRoleBadge.Role.allCases, id: \.self) { role in
                        SelectRoleBadge(role: role, isNeutral: isNeutral)
                    }
                }
            }
            SelectRoleBadge(role: .admin, isNeutral: true, isLarge: true)
        }
        .padding(Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
