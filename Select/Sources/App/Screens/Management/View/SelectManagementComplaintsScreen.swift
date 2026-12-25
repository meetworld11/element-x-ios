//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Complaints (Figma «Жалобы» 1:1395): the reason, the attached messages, then dismiss, remove from the group or block.
/// A possible minor stands out. Figma's «Предупредить» isn't in the backend.
struct SelectManagementComplaintsScreen: View {
    let model: SelectManagementModel
    @State private var removal: OpenedComplaint?
    @State private var blocking: OpenedComplaint?
    
    private struct OpenedComplaint: Identifiable {
        let complaint: SelectComplaintSummary
        var id: String {
            complaint.complaintID
        }
    }
    
    var body: some View {
        SelectNestedScreen(title: SL10n.screenSelectManagementComplaints, spacing: Spacing.s12) {
            if model.complaints.isEmpty, model.failedItems.contains(.complaints) {
                SelectManagementLoadError { await model.loadComplaints() }
            } else if model.complaints.isEmpty, model.loadedItems.contains(.complaints) {
                SelectEmptyState(icon: .checkCircle, title: SL10n.screenSelectManagementComplaintsEmptyTitle, message: SL10n.screenSelectManagementComplaintsEmptyMessage)
                    .selectCenteredInScreen()
            } else if !model.complaints.isEmpty {
                LazyVStack(spacing: Spacing.s12) {
                    ForEach(model.complaints, id: \.complaintID) { complaint in
                        SelectComplaintCard(model: model, complaint: complaint) {
                            removal = OpenedComplaint(complaint: complaint)
                        } onBlock: {
                            blocking = OpenedComplaint(complaint: complaint)
                        }
                    }
                }
                Text(SL10n.screenSelectManagementComplaintsFootnote)
                    .font(.select.caption)
                    .foregroundStyle(.select.textSecondary)
                    .padding(.horizontal, Spacing.s4)
            }
        }
        .task {
            await model.loadComplaints()
            await model.loadGroups()
        }
        .selectSheet(item: $removal) { removal in
            SelectRemoveMemberSheet(name: model.name(of: removal.complaint.targetUserID)) {
                Task {
                    if await model.removeFromGroup(removal.complaint) {
                        self.removal = nil
                    }
                }
            } onCancel: {
                self.removal = nil
            }
            .selectManagementSheet(model)
        }
        .selectSheet(item: $blocking) { blocking in
            SelectBlockUserSheet(reason: blocking.complaint.reasonTitle, isWorking: model.isWorking) { reason in
                Task {
                    if await model.resolve(blocking.complaint, resolution: "blocked", blockReason: reason) {
                        self.blocking = nil
                    }
                }
            } onCancel: {
                self.blocking = nil
            }
            .selectManagementSheet(model)
        }
        .selectManagementFailureAlert(model, isCovered: removal != nil || blocking != nil)
    }
}

private struct SelectComplaintCard: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let model: SelectManagementModel
    let complaint: SelectComplaintSummary
    let onRemove: () -> Void
    let onBlock: () -> Void
    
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
                Text(SelectManagementDate(complaint.createdAt, now: model.now()).short)
                    .font(.select.caption)
                    .foregroundStyle(.select.textSecondary)
                    .multilineTextAlignment(.trailing)
            }
            Text(model.text(of: complaint))
                .font(.select.bodySecondary)
                .lineSpacing(Spacing.s2)
                .foregroundStyle(.select.textPrimary)
            if let messages = model.complaintDetails[complaint.complaintID]?.messages, !messages.isEmpty {
                VStack(alignment: .leading, spacing: Spacing.s8) {
                    Text(SL10n.screenSelectManagementComplaintMessages(messages.count))
                        .font(.select.captionMedium)
                        .foregroundStyle(.select.textSecondary)
                    ForEach(messages, id: \.eventID) { message in
                        Text(message.body)
                            .font(.select.bodySecondary)
                            .lineSpacing(Spacing.s2)
                            .foregroundStyle(.select.textPrimary)
                            .padding(Spacing.s12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(.select.bgSecondary, in: RoundedRectangle(cornerRadius: Radius.inputCompact, style: .continuous))
                    }
                }
            }
            if model.isIncomplete(complaint) {
                SelectManagementRetry(title: SL10n.screenSelectManagementComplaintIncomplete) { await model.reload(complaint) }
            }
            if complaint.status == .resolved {
                Text(SL10n.screenSelectManagementComplaintResolved)
                    .font(.select.captionEmphasis)
                    .foregroundStyle(.select.accent)
            } else {
                actions
                    .allowsHitTesting(!model.isWorking)
            }
        }
        .padding(Spacing.s16)
        .selectCard(border: isUrgent ? .select.badgeAdmin : .select.borderDivider, lineWidth: isUrgent ? 2 : 1)
        .task {
            await model.loadDetails(of: complaint.complaintID)
            await model.loadNames([complaint.authorID, complaint.targetUserID])
        }
    }
    
    /// A possible minor, until someone decides.
    private var isUrgent: Bool {
        complaint.reason == SelectReportModel.Reason.minor.rawValue && complaint.status != .resolved
    }
    
    @ViewBuilder
    private var reason: some View {
        if isUrgent {
            Text(complaint.reasonTitle)
                .font(.select.captionEmphasis)
                .foregroundStyle(.select.textOnBadge)
                .padding(.horizontal, Spacing.s6)
                .padding(.vertical, Spacing.s3)
                .background(.select.badgeAdmin, in: RoundedRectangle(cornerRadius: Radius.bubbleTail, style: .continuous))
        } else {
            Text(complaint.reasonTitle)
                .font(.select.bodySecondaryEmphasis)
                .foregroundStyle(.select.textPrimary)
        }
    }
    
    @ViewBuilder
    private var actions: some View {
        if model.group(of: complaint) == nil {
            SelectButtonRow {
                declineButton
                blockButton
            }
        } else {
            VStack(spacing: Spacing.s8) {
                declineButton
                SelectButtonRow {
                    Button(SL10n.actionSelectRemove, action: onRemove)
                        .buttonStyle(.select(.secondary, size: .compact, fillsWidth: true))
                        .accessibilityLabel(SL10n.a11ySelectRemove(model.name(of: complaint.targetUserID)))
                    blockButton
                }
            }
        }
    }
    
    private var declineButton: some View {
        Button(SL10n.actionSelectDecline) {
            Task { await model.resolve(complaint, resolution: "dismissed") }
        }
        .buttonStyle(.select(.secondary, size: .compact, fillsWidth: true))
        .accessibilityLabel(SL10n.a11ySelectComplaintDecline(model.name(of: complaint.targetUserID)))
    }
    
    private var blockButton: some View {
        Button(SL10n.actionSelectBlock, action: onBlock)
            .buttonStyle(.select(.danger, size: .compact, fillsWidth: true))
            .accessibilityLabel(SL10n.a11ySelectBlock(model.name(of: complaint.targetUserID)))
    }
}

// MARK: - Previews

struct SelectManagementComplaintsScreen_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        NavigationStack {
            SelectManagementComplaintsScreen(model: SelectManagementFrames.model())
        }
        .previewLayout(.fixed(width: 402, height: 1048))
        NavigationStack {
            // Without a group there's no one to remove from it.
            SelectManagementComplaintsScreen(model: SelectManagementFixtures.model())
        }
        .previewDisplayName("Outside groups")
        NavigationStack {
            SelectManagementComplaintsScreen(model: SelectManagementFixtures.emptyModel())
        }
        .previewDisplayName("Empty")
        NavigationStack {
            SelectManagementComplaintsScreen(model: SelectManagementFixtures.failingModel())
        }
        .previewDisplayName("Not loaded")
    }
}
