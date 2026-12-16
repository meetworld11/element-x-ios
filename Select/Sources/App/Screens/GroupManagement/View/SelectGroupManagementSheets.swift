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
        SelectBottomSheet(title: SL10n.screenSelectGroupManagementDeclineTitle, message: SL10n.screenSelectGroupManagementDeclineMessage(name)) {
            VStack(spacing: 0) {
                ForEach(SelectDeclineReason.allCases, id: \.self) { option in
                    SelectListRow(title: option.title, accessory: .radio(isSelected: reason == option)) { reason = option }
                }
            }
            .selectCard()
            SelectTextArea(placeholder: SL10n.screenSelectGroupManagementCommentPlaceholder, text: $comment, title: SL10n.screenSelectGroupManagementComment)
            SelectButtonRow {
                Button(SL10n.actionSelectCancel, action: onCancel)
                    .buttonStyle(.select(.secondary, size: .compact, fillsWidth: true))
                Button(SL10n.actionSelectDecline) { onDecline(SelectDeclineReason.text(reason, comment: comment)) }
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
        SelectBottomSheet(title: SL10n.screenSelectGroupManagementRemoveTitle, message: SL10n.screenSelectGroupManagementRemoveMessage(name)) {
            VStack(spacing: Spacing.s8) {
                Button(SL10n.actionSelectRemove, action: onRemove)
                    .buttonStyle(.select(.danger, fillsWidth: true))
                Button(SL10n.actionSelectCancel, action: onCancel)
                    .buttonStyle(.select(.secondary, fillsWidth: true))
            }
        }
    }
}

/// Picks a new moderator among the members (Figma «Модераторы группы» 1:2673).
struct SelectAssignModeratorSheet: View {
    let candidates: [SelectGroupManagementModel.Member]
    let mediaProvider: MediaProviderProtocol?
    let onAssign: (SelectGroupManagementModel.Member) -> Void
    let onCancel: () -> Void
    
    @State private var query = ""
    
    var body: some View {
        SelectBottomSheet(title: SL10n.screenSelectGroupManagementAssignTitle) {
            SelectSearchField(prompt: SL10n.screenSelectGroupManagementSearch, text: $query)
            SelectCardRows(data: candidates.filter(matching: query), id: \.id) { member in
                SelectGroupMemberRow(member: member, subtitle: SL10n.commonRoleMember, mediaProvider: mediaProvider) {
                    Button(SL10n.actionSelectAssign) { onAssign(member) }
                        .buttonStyle(.select(size: .compact))
                }
            }
            Button(SL10n.actionSelectCancel, action: onCancel)
                .buttonStyle(.select(.text, fillsWidth: true))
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
        SelectAssignModeratorSheet(candidates: candidates, mediaProvider: nil, onAssign: { _ in }, onCancel: { })
            .previewLayout(.sizeThatFits)
            .previewDisplayName("Assign")
    }
}
