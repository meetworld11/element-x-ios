//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The banner under the header of a chat with someone the user blocked (Figma «Личный чат: собеседник заблокирован» 1:4161).
struct SelectBlockedBanner: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let onUnblock: () -> Void
    
    var body: some View {
        // At accessibility sizes the button goes under the text.
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s12)) : AnyLayout(HStackLayout(spacing: Spacing.s8))
        layout {
            HStack(spacing: Spacing.s8) {
                SelectIconView(.prohibit, size: 20, relativeTo: .subheadline)
                    .foregroundStyle(.select.danger)
                Text(SL10n.screenSelectRoomBlocked)
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            Button(action: onUnblock) {
                Text(SL10n.actionSelectUnblock)
                    .font(.select.bodySecondaryEmphasis)
                    .foregroundStyle(.select.accent)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s10)
        .background(Color.select.danger.opacity(0.1))
        .overlay(alignment: .bottom) { SelectDivider() }
    }
}

/// The requests to join a closed group, for those who answer them (Figma «Группа: запросы на вступление» 1:4485).
struct SelectKnockRequestsBanner: View {
    @ScaledMetric(relativeTo: .body) private var iconSide: CGFloat = 36
    let count: Int
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.s12) {
                SelectIconView(.userPlus, size: 20)
                    .foregroundStyle(.select.textOnAccent)
                    .frame(width: iconSide, height: iconSide)
                    .background(.select.accent, in: Circle())
                Text(SL10n.screenSelectRoomKnockRequests(count))
                    .font(.select.bodyEmphasis)
                    .foregroundStyle(.select.textPrimary)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                SelectIconView(.caretRight, size: 20)
                    .foregroundStyle(.select.accent)
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s10)
            .background(.select.accentSubtle, in: shape)
            // The colour is translucent, and messages scroll under it.
            .background(.select.bgTimeline, in: shape)
            .overlay {
                shape.strokeBorder(Color.select.accent.opacity(0.2), lineWidth: 1)
            }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, Spacing.s12)
        .padding(.vertical, Spacing.s12)
    }
    
    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
    }
}

/// The call in progress above the timeline (Figma «Группа: идёт звонок» 1:4087).
struct SelectOngoingCallBanner: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// 0 while unknown.
    let participantCount: Int
    /// `nil` when the user can't join calls here or is already in this one.
    let onJoin: (() -> Void)?
    
    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s12)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
        layout {
            Text(title)
                .font(.select.bodySecondary)
                .foregroundStyle(.select.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let onJoin {
                Button(SL10n.actionSelectJoinCall, action: onJoin)
                    .buttonStyle(.select(size: .capsule))
                    .accessibilityIdentifier(SelectA11yIdentifiers.roomJoinCall)
            }
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s12)
        .selectCard()
        .selectShadow(SelectShadow.small)
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s8)
    }
    
    private var title: String {
        guard participantCount > 0 else { return SL10n.screenSelectRoomOngoingCallTitle }
        return "\(SL10n.screenSelectRoomOngoingCallTitle) · \(SL10n.screenSelectGroupMembers(participantCount))"
    }
}

/// What new members of an open group see, above the composer (Figma «Группа: открытая (с шифрованием)» 1:4007).
struct SelectOpenGroupNotice: View {
    var body: some View {
        HStack(alignment: .top, spacing: Spacing.s8) {
            SelectIconView(.globe, size: 16, relativeTo: .footnote)
            Text("\(SL10n.screenSelectRoomOpenGroupTitle) \(SL10n.screenSelectRoomOpenGroupMessage)")
                .font(.select.captionEmphasis)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(.select.textPrimary)
        .padding(.horizontal, Spacing.s12)
        .padding(.vertical, Spacing.s8)
        .background(.select.bgInput, in: RoundedRectangle(cornerRadius: Radius.avatarSmall, style: .continuous))
        .accessibilityElement(children: .combine)
        // It stays above the composer, so a larger text would leave no room for the messages.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .padding(.horizontal, Spacing.s12)
        .padding(.top, Spacing.s8)
    }
}

// MARK: - Previews

struct SelectRoomBanners_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            SelectBlockedBanner { }
            SelectKnockRequestsBanner(count: 1) { }
            SelectKnockRequestsBanner(count: 3) { }
            SelectOngoingCallBanner(participantCount: 12) { }
            SelectOngoingCallBanner(participantCount: 0, onJoin: nil)
            SelectOpenGroupNotice()
                .padding(.bottom, Spacing.s8)
                .background(Color.select.bgCard)
        }
        .padding(.vertical, Spacing.s16)
        .background(Color.select.bgTimeline)
        .previewLayout(.sizeThatFits)
    }
}
