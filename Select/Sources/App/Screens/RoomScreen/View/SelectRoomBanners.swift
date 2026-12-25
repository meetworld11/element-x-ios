//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A glass strip under the header of a chat: an icon, what's going on and what to do about it.
struct SelectRoomBanner: View {
    struct Action {
        let title: String
        var kind = SelectButtonStyle.Kind.secondary
        var accessibilityIdentifier = ""
        let perform: () -> Void
    }
    
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let icon: SelectIcon
    var iconColor = Color.select.accent
    let text: String
    var action: Action?
    
    var body: some View {
        // At accessibility sizes the button goes under the text.
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s12)) : AnyLayout(HStackLayout(spacing: Spacing.s8))
        layout {
            HStack(spacing: Spacing.s10) {
                SelectIconView(icon, size: 20, relativeTo: .subheadline)
                    .foregroundStyle(iconColor)
                Text(text)
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if let action {
                Button(action.title, action: action.perform)
                    .buttonStyle(.select(action.kind, size: .capsule))
                    .accessibilityIdentifier(action.accessibilityIdentifier)
            }
        }
        .padding(.leading, Spacing.s16)
        .padding(.trailing, action == nil || dynamicTypeSize.isAccessibilitySize ? Spacing.s16 : Spacing.s8)
        .padding(.vertical, Spacing.s8)
        .frame(minHeight: 52)
        .selectGlass(in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .padding(.horizontal, Spacing.s12)
        .padding(.top, Spacing.s8)
    }
}

/// The requests to join a closed group, for those who answer them.
struct SelectKnockRequestsBanner: View {
    let count: Int
    let action: () -> Void
    
    var body: some View {
        SelectRoomBanner(icon: .userPlus, text: SL10n.screenSelectRoomKnockRequests(count), action: .init(title: SL10n.actionOpen, perform: action))
    }
}

/// The call in progress above the timeline.
struct SelectOngoingCallBanner: View {
    /// 0 while unknown.
    let participantCount: Int
    /// `nil` when the user can't join calls here or is already in this one.
    let onJoin: (() -> Void)?
    
    var body: some View {
        SelectRoomBanner(icon: .videoCamera, text: title, action: onJoin.map { onJoin in
            .init(title: SL10n.actionSelectJoinCall, kind: .primary, accessibilityIdentifier: SelectA11yIdentifiers.roomJoinCall, perform: onJoin)
        })
    }
    
    private var title: String {
        guard participantCount > 0 else { return SL10n.screenSelectRoomOngoingCallTitle }
        return SL10n.screenSelectRoomOngoingCallMembers(SL10n.screenSelectGroupMembers(participantCount))
    }
}

// MARK: - Previews

struct SelectRoomBanners_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s8) {
            SelectKnockRequestsBanner(count: 1) { }
            SelectKnockRequestsBanner(count: 3) { }
            SelectOngoingCallBanner(participantCount: 12) { }
            SelectOngoingCallBanner(participantCount: 0, onJoin: nil)
            SelectRoomBanner(icon: .warning, iconColor: .select.badgeAdminText, text: "Анна Смирнова: ключи шифрования изменились", action: .init(title: "Понятно") { })
        }
        .padding(.vertical, Spacing.s16)
        .background(Color.select.bgTimeline)
        .previewLayout(.sizeThatFits)
    }
}
