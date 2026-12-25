//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Complaints: whom they are about, the attached messages, then dismiss, remove from the group or block.
/// A possible minor stands out.
struct SelectManagementComplaintsScreen: View {
    let model: SelectManagementModel
    @State private var removal: SelectComplaintSummary?
    /// Apart from the complaint, whose person stays in the alert while it closes.
    @State private var isRemoving = false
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
                            removal = complaint
                            isRemoving = true
                        } onBlock: {
                            blocking = OpenedComplaint(complaint: complaint)
                        }
                    }
                }
                Text(SL10n.screenSelectManagementComplaintsFootnote)
                    .font(.select.caption)
                    .foregroundStyle(.select.textSecondary)
                    .padding(.horizontal, Spacing.s16)
            }
        }
        .task {
            await model.loadComplaints()
            await model.loadGroups()
        }
        .selectConfirmation(SL10n.screenSelectGroupManagementRemoveTitle,
                            isPresented: $isRemoving,
                            message: SL10n.screenSelectGroupManagementRemoveMessage(removal.map { model.name(of: $0.targetUserID) } ?? ""),
                            actionTitle: SL10n.actionSelectRemove) {
            guard let removal else { return }
            Task { await model.removeFromGroup(removal) }
        }
        .selectSheet(item: $blocking, background: .select.bgGrouped) { blocking in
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
        .selectManagementFailureAlert(model, isCovered: blocking != nil)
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
                SelectManagementTag(title: complaint.reasonTitle, isDanger: isUrgent)
                    .layoutPriority(1)
                if !isStacked {
                    Spacer(minLength: 0)
                }
                Text(SelectManagementDate(complaint.createdAt, now: model.now()).short)
                    .font(.select.caption)
                    .foregroundStyle(.select.textSecondary)
                    .multilineTextAlignment(.trailing)
            }
            HStack(spacing: Spacing.s12) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(targetName)
                        .font(.select.bodyEmphasis)
                        .foregroundStyle(.select.textPrimary)
                    Text(model.text(of: complaint))
                        .font(.select.caption)
                        .foregroundStyle(.select.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                // Three buttons don't fit in a row.
                if complaint.status != .resolved, model.group(of: complaint) != nil {
                    SelectMoreMenu(name: targetName) {
                        Button(SL10n.actionSelectRemove, role: .destructive, action: onRemove)
                    }
                    .disabled(model.isWorking)
                }
            }
            if let messages = model.complaintDetails[complaint.complaintID]?.messages, !messages.isEmpty {
                VStack(alignment: .leading, spacing: Spacing.s6) {
                    ForEach(messages, id: \.eventID) { message in
                        Text(message.body)
                            .font(.select.bodySecondary)
                            .foregroundStyle(.select.textPrimary)
                            .padding(.horizontal, Spacing.s12)
                            .padding(.vertical, Spacing.s8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(.select.bgGrouped, in: RoundedRectangle(cornerRadius: Radius.inputCompact, style: .continuous))
                    }
                }
            }
            if model.isIncomplete(complaint) {
                incomplete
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
        .selectCard()
        .task {
            await model.loadDetails(of: complaint.complaintID)
            await model.loadNames([complaint.authorID, complaint.targetUserID])
        }
    }
    
    /// A possible minor, until someone decides.
    private var isUrgent: Bool {
        complaint.reason == SelectReportModel.Reason.minor.rawValue && complaint.status != .resolved
    }
    
    private var targetName: String {
        model.name(of: complaint.targetUserID)
    }
    
    private var incomplete: some View {
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s4)) : AnyLayout(HStackLayout(spacing: Spacing.s8))
        return layout {
            Text(SL10n.screenSelectManagementComplaintIncomplete)
                .font(.select.bodySecondary)
                .foregroundStyle(.select.danger)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button { Task { await model.reload(complaint) } } label: {
                Text(SL10n.actionSelectRetry)
                    .font(.select.bodySecondaryEmphasis)
                    .foregroundStyle(.select.accent)
                    // Taller to the touch without moving what's around the button.
                    .contentShape(Rectangle().inset(by: -Spacing.s12))
            }
            .buttonStyle(.plain)
        }
    }
    
    private var actions: some View {
        SelectButtonRow {
            Button(SL10n.actionSelectDecline) {
                Task { await model.resolve(complaint, resolution: "dismissed") }
            }
            .buttonStyle(.select(.secondary, size: .compact, fillsWidth: true))
            .accessibilityLabel(SL10n.a11ySelectComplaintDecline(targetName))
            Button(SL10n.actionSelectBlock, action: onBlock)
                .buttonStyle(.select(.danger, size: .compact, fillsWidth: true))
                .accessibilityLabel(SL10n.a11ySelectBlock(targetName))
        }
    }
}

// MARK: - Previews

struct SelectManagementComplaintsScreen_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        NavigationStack {
            SelectManagementComplaintsScreen(model: SelectManagementFrames.model())
        }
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
