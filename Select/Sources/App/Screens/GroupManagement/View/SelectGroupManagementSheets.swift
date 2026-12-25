//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Declines a join request with a reason (Figma «Управление группой: отклонить с причиной» 1:4220).
struct SelectDeclineRequestSheet: View {
    let name: String
    let onDecline: (String) -> Void
    let onCancel: () -> Void
    
    @State private var reason: SelectDeclineReason?
    @State private var comment = ""
    
    var body: some View {
        SelectBottomSheet(title: SL10n.screenSelectGroupManagementDeclineTitle, message: SL10n.screenSelectGroupManagementDeclineMessage(name),
                          titleFont: .select.bodyEmphasis, horizontalPadding: Spacing.s16) {
            VStack(spacing: 0) {
                ForEach(SelectDeclineReason.allCases, id: \.self) { option in
                    SelectListRow(title: option.title, accessory: .radio(isSelected: reason == option), minHeight: 48) { reason = option }
                }
            }
            .selectCard()
            SelectTextArea(placeholder: SL10n.screenSelectGroupManagementCommentPlaceholder, text: $comment, title: SL10n.screenSelectGroupManagementComment, isCompact: true)
            SelectButtonRow {
                Button(SL10n.actionSelectCancel, action: onCancel)
                    .buttonStyle(.select(.secondary, size: .compact, fillsWidth: true))
                Button(SL10n.actionSelectDecline) { onDecline(SelectModerationReason.encode(reason?.code, comment: comment)) }
                    .buttonStyle(.select(.danger, size: .compact, fillsWidth: true))
            }
        }
    }
}

/// Confirms removing a member (Figma «Управление группой: подтверждение исключения» 1:5209).
struct SelectRemoveMemberSheet: View {
    let name: String
    let onRemove: () -> Void
    let onCancel: () -> Void
    
    var body: some View {
        SelectBottomSheet(title: SL10n.screenSelectGroupManagementRemoveTitle, message: SL10n.screenSelectGroupManagementRemoveMessage(name),
                          messageTopPadding: Spacing.s4, horizontalPadding: Spacing.s16) {
            VStack(spacing: Spacing.s8) {
                Button(SL10n.actionSelectRemove, action: onRemove)
                    .buttonStyle(.select(.danger, size: .medium, fillsWidth: true))
                Button(SL10n.actionSelectCancel, action: onCancel)
                    .buttonStyle(.select(.secondary, size: .medium, fillsWidth: true))
            }
        }
    }
}

/// Picks a new moderator among the members (Figma «Модераторы группы» 1:2673); swiping down closes it.
struct SelectAssignModeratorSheet: View {
    let candidates: [SelectGroupManagementModel.Member]
    let mediaProvider: MediaProviderProtocol?
    let onAssign: (SelectGroupManagementModel.Member) -> Void
    
    @State private var query = ""
    
    var body: some View {
        SelectBottomSheet(title: SL10n.screenSelectGroupManagementAssignTitle, horizontalPadding: Spacing.s16) {
            SelectSearchField(prompt: SL10n.screenSelectGroupManagementSearch, text: $query)
            let members = candidates.filter(matching: query)
            // This many fill the screen, whatever height a lazy stack estimates.
            SelectCardRows(data: members, id: \.id, isLazy: members.count > 20) { member in
                SelectGroupMemberRow(member: member, subtitle: SL10n.commonRoleMember, mediaProvider: mediaProvider) {
                    Button(SL10n.actionSelectAssign) { onAssign(member) }
                        .buttonStyle(.select(size: .compact, fillsWidth: true))
                        .accessibilityLabel(SL10n.a11ySelectAssign(member.name))
                }
            }
        }
    }
}

// MARK: - Previews

struct SelectGroupManagementSheets_Previews: PreviewProvider, TestablePreview {
    static let candidates = [("elena", "Елена Крылова"), ("maria", "Мария Волкова"), ("tatiana", "Татьяна Аксёнова")].map {
        SelectGroupManagementModel.Member(id: "@\($0.0):select.test", name: $0.1, avatarURL: nil, powerLevel: 0)
    }
    
    static var previews: some View {
        SelectDeclineRequestSheet(name: "Анна Беляева", onDecline: { _ in }, onCancel: { })
            .previewLayout(.sizeThatFits)
            .previewDisplayName("Decline")
        SelectRemoveMemberSheet(name: "Ирина Белова", onRemove: { }, onCancel: { })
            .previewLayout(.sizeThatFits)
            .previewDisplayName("Remove")
        SelectAssignModeratorSheet(candidates: candidates, mediaProvider: nil) { _ in }
            .previewLayout(.sizeThatFits)
            .previewDisplayName("Assign")
    }
}
