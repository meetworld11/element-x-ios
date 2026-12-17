//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Complaints (Figma «Жалобы» 1:1395): the reason, the attached messages, dismiss or block. A possible minor stands out.
/// Figma's «Предупредить» and «Исключить» have no backend for a complaint.
struct SelectManagementComplaintsScreen: View {
    let model: SelectManagementModel
    
    var body: some View {
        SelectNestedScreen(parentTitle: SL10n.screenSelectTabManagement, title: SL10n.screenSelectManagementComplaints) {
            if model.complaints.isEmpty {
                SelectEmptyState(icon: .checkCircle, title: SL10n.screenSelectManagementComplaintsEmptyTitle, message: SL10n.screenSelectManagementComplaintsEmptyMessage)
                    .selectCenteredInScreen()
            } else {
                LazyVStack(spacing: Spacing.s12) {
                    ForEach(model.complaints, id: \.complaintID) { complaint in
                        SelectComplaintCard(model: model, complaint: complaint)
                    }
                }
                Text(SL10n.screenSelectManagementComplaintsFootnote)
                    .font(.select.caption)
                    .foregroundStyle(.select.textSecondary)
                    .padding(.horizontal, Spacing.s4)
            }
        }
        .task { await model.loadComplaints() }
    }
}

private struct SelectComplaintCard: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let model: SelectManagementModel
    let complaint: SelectComplaintSummary
    
    var body: some View {
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let header = isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s8)) : AnyLayout(HStackLayout(spacing: Spacing.s8))
        VStack(alignment: .leading, spacing: Spacing.s12) {
            header {
                reason
                    .layoutPriority(1)
                if !isStacked {
                    Spacer(minLength: 0)
                }
                Text(complaint.createdAt.selectManagementFormatted)
                    .font(.select.caption)
                    .foregroundStyle(.select.textSecondary)
                    .multilineTextAlignment(.trailing)
            }
            Text(SL10n.screenSelectManagementComplaintFrom(model.name(of: complaint.authorID), model.name(of: complaint.targetUserID)))
                .font(.select.bodySecondary)
                .foregroundStyle(.select.textPrimary)
            if let messages = model.complaintDetails[complaint.complaintID]?.messages, !messages.isEmpty {
                VStack(alignment: .leading, spacing: Spacing.s8) {
                    Text(SL10n.screenSelectManagementComplaintMessages(messages.count))
                        .font(.select.caption)
                        .foregroundStyle(.select.textSecondary)
                    ForEach(messages, id: \.eventID) { message in
                        Text(message.body)
                            .font(.select.bodySecondary)
                            .foregroundStyle(.select.textPrimary)
                            .padding(Spacing.s12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(.select.bgSecondary, in: RoundedRectangle(cornerRadius: Radius.inputCompact, style: .continuous))
                    }
                }
            }
            if complaint.status == .resolved {
                Text(SL10n.screenSelectManagementComplaintResolved)
                    .font(.select.captionEmphasis)
                    .foregroundStyle(.select.accent)
            } else {
                actions
            }
        }
        .padding(Spacing.s16)
        .selectCard(border: isUrgent ? .select.badgeAdmin : .select.borderDivider, lineWidth: isUrgent ? 2 : 1)
        .task {
            await model.loadDetails(of: complaint.complaintID)
            await model.loadNicks([complaint.authorID, complaint.targetUserID])
        }
    }
    
    /// A possible minor, until someone decides.
    private var isUrgent: Bool {
        complaint.reason == SelectReportModel.Reason.minor.rawValue && complaint.status != .resolved
    }
    
    @ViewBuilder
    private var reason: some View {
        let title = SelectReportModel.Reason(rawValue: complaint.reason)?.title ?? complaint.reason
        if isUrgent {
            Text(title)
                .font(.select.captionEmphasis)
                .foregroundStyle(.select.textOnBadge)
                .padding(.horizontal, Spacing.s8)
                .padding(.vertical, Spacing.s4)
                .background(.select.badgeAdmin, in: RoundedRectangle(cornerRadius: Radius.avatarSmall, style: .continuous))
        } else {
            Text(title)
                .font(.select.bodySecondaryEmphasis)
                .foregroundStyle(.select.textPrimary)
        }
    }
    
    private var actions: some View {
        SelectButtonRow {
            Button(SL10n.actionSelectDecline) {
                Task { await model.resolve(complaint, resolution: "dismissed", blocksTarget: false) }
            }
            .buttonStyle(.select(.secondary, size: .compact, fillsWidth: true))
            Button(SL10n.actionSelectBlock) {
                Task { await model.resolve(complaint, resolution: "blocked", blocksTarget: true) }
            }
            .buttonStyle(.select(.danger, size: .compact, fillsWidth: true))
        }
    }
}

// MARK: - Previews

struct SelectManagementComplaintsScreen_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        NavigationStack {
            SelectManagementComplaintsScreen(model: SelectManagementFrames.model())
        }
        .previewLayout(.fixed(width: 402, height: 1048))
    }
}
