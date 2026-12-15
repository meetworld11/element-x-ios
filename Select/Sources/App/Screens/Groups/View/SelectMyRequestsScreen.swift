//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The user's requests to join closed groups («Мои запросы», `GET /me/requests`): waiting, approved or
/// rejected with the reason and when asking again is possible.
struct SelectMyRequestsScreen: View {
    let apiClient: SelectAPIClientProtocol
    var now = Date.now
    var onOpen: (SelectGroupSummary) -> Void
    
    @State private var requests: [SelectJoinRequest]?
    @State private var hasFailed = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.s12) {
                if let requests {
                    if requests.isEmpty {
                        SelectEmptyState(icon: .userPlus, title: SL10n.screenSelectMyRequestsEmptyTitle, message: SL10n.screenSelectMyRequestsEmptyMessage)
                    } else {
                        ForEach(requests, id: \.group.groupID, content: row)
                    }
                } else if hasFailed {
                    SelectEmptyState(icon: .warningCircle, title: SL10n.screenSelectGroupsErrorTitle, message: SL10n.screenSelectGroupsErrorMessage)
                } else {
                    ProgressView()
                        .padding(.top, Spacing.s32)
                }
            }
            .padding(Spacing.s16)
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .navigationTitle(SL10n.screenSelectMyRequestsTitle)
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
        .refreshable { await load() }
    }
    
    private func row(_ request: SelectJoinRequest) -> some View {
        Button { onOpen(request.group) } label: {
            VStack(alignment: .leading, spacing: Spacing.s4) {
                Text(request.group.name)
                    .font(.select.bodyEmphasis)
                    .foregroundStyle(.select.textPrimary)
                Text(SelectGroupRejoin.statusText(request, now: now))
                    .font(.select.bodySecondary)
                    .foregroundStyle(request.status == .rejected ? .select.danger : .select.textSecondary)
                if let reason = request.reason, request.status == .rejected {
                    Text(SL10n.screenSelectGroupReason(reason))
                        .font(.select.caption)
                        .foregroundStyle(.select.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s16)
            .background(.select.bgCard, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        }
        .buttonStyle(.plain)
    }
    
    private func load() async {
        switch await apiClient.myRequests() {
        case .success(let requests):
            self.requests = requests
        case .failure(let error):
            MXLog.error("Failed loading my requests: \(error)")
            hasFailed = true
        }
    }
}

/// When the user can ask a group again, in words.
enum SelectGroupRejoin {
    /// Whether a request or join is refused until `rejoinAllowedAt`.
    static func isBlocked(until rejoinAllowedAt: Date?, now: Date) -> Bool {
        rejoinAllowedAt.map { $0 > now } ?? false
    }
    
    /// «Снова можно после 15 дек., 13:00».
    static func againText(_ rejoinAllowedAt: Date) -> String {
        SL10n.screenSelectGroupRejoinAfter(rejoinAllowedAt.formatted(.dateTime.day().month(.abbreviated).hour().minute()))
    }
    
    static func statusText(_ request: SelectJoinRequest, now: Date) -> String {
        switch request.status {
        case .knocked: SL10n.screenSelectGroupRequestWaiting
        case .invited: SL10n.screenSelectGroupJoining
        case .joined: SL10n.screenSelectGroupRequestApproved
        case .withdrawn: SL10n.screenSelectGroupRequestWithdrawn
        case .rejected:
            if let rejoinAllowedAt = request.rejoinAllowedAt, isBlocked(until: rejoinAllowedAt, now: now) {
                "\(SL10n.screenSelectGroupRequestRejected) · \(againText(rejoinAllowedAt))"
            } else {
                SL10n.screenSelectGroupRequestRejected
            }
        }
    }
}

// MARK: - Previews

struct SelectMyRequestsScreen_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        NavigationStack {
            SelectMyRequestsScreen(apiClient: SelectAPIClientMock(.existingUser), now: .init(timeIntervalSince1970: 1_800_000_000)) { _ in }
        }
    }
}
