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
    /// The timeline has the colour of the grey badge: there it's as white as a bubble.
    var isOnTimeline = false
    
    var body: some View {
        Text(title)
            .font(.select.captionEmphasis)
            .foregroundStyle(foreground)
            .lineLimit(1)
            .padding(.horizontal, Spacing.s8)
            .padding(.vertical, Spacing.s3)
            .background(background, in: Capsule(style: .circular))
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
        case .admin: .select.badgeAdminText
        case .moderator: .select.badgeModerator
        case .manager, .model: .select.textPrimary
        }
    }
    
    private var background: Color {
        switch role {
        case .admin: .select.badgeAdminSubtle
        case .moderator: .select.accentSubtle
        case .manager, .model: isOnTimeline ? .select.bubbleIncoming : .select.bgSecondary
        }
    }
}

// MARK: - Previews

struct SelectRoleBadge_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        SelectFlowLayout(spacing: Spacing.s12) {
            ForEach(SelectRoleBadge.Role.allCases, id: \.self) { role in
                SelectRoleBadge(role: role)
            }
        }
        .padding(Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
