//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Declines a join request with a reason.
struct SelectDeclineRequestSheet: View {
    let name: String
    let onDecline: (String) -> Void
    let onCancel: () -> Void
    
    @State private var reason: SelectDeclineReason?
    @State private var comment = ""
    
    var body: some View {
        SelectBottomSheet(title: SL10n.screenSelectGroupManagementDeclineTitle, message: SL10n.screenSelectGroupManagementDeclineMessage(name),
                          isForm: true, cancel: onCancel) {
            VStack(spacing: 0) {
                ForEach(SelectDeclineReason.allCases, id: \.self) { option in
                    SelectListRow(title: option.title, accessory: .radio(isSelected: reason == option)) { reason = option }
                }
            }
            .selectCard()
            SelectTextArea(placeholder: SL10n.screenSelectGroupManagementCommentPlaceholder, text: $comment, lineLimit: 1...5, fill: .select.bgCard)
            Button(SL10n.actionSelectDecline) { onDecline(SelectModerationReason.encode(reason?.code, comment: comment)) }
                .buttonStyle(.select(.danger, fillsWidth: true))
        }
    }
}

/// Picks a new moderator among the members; swiping down closes it.
struct SelectAssignModeratorSheet: View {
    let candidates: [SelectGroupManagementModel.Member]
    let mediaProvider: MediaProviderProtocol?
    let onAssign: (SelectGroupManagementModel.Member) -> Void
    
    @State private var query = ""
    
    var body: some View {
        SelectBottomSheet(title: SL10n.actionSelectAssignModerator, isForm: true) {
            SelectSearchField(prompt: SL10n.screenSelectGroupManagementSearch, text: $query, fill: .select.bgCard)
            let members = candidates.filter(matching: query)
            // This many fill the screen, whatever height a lazy stack estimates.
            SelectCardRows(data: members, id: \.id, isLazy: members.count > 20, dividerInset: Spacing.s16 + 44 + Spacing.s12) { member in
                SelectGroupMemberRow(member: member, mediaProvider: mediaProvider) {
                    Button(SL10n.actionSelectAssign) { onAssign(member) }
                        .buttonStyle(.select(.secondary, size: .capsule))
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
        SelectAssignModeratorSheet(candidates: candidates, mediaProvider: nil) { _ in }
            .previewLayout(.sizeThatFits)
            .previewDisplayName("Assign")
    }
}
