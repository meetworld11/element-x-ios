//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The user's requests to join closed groups (Figma «Мои запросы» 2004:208, `GET /me/requests`): the ones waiting
/// for an answer, then the answered ones with the reason and when asking again is possible.
struct SelectMyRequestsScreen: View {
    let apiClient: SelectAPIClientProtocol
    var mediaProvider: MediaProviderProtocol?
    var now = Date.now
    /// The requests before they load, for previews.
    var initialRequests: [SelectJoinRequest]?
    var onOpen: (SelectGroupSummary) -> Void
    
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var loadedRequests: [SelectJoinRequest]?
    @State private var hasFailed = false
    
    var body: some View {
        SelectNestedScreen(title: SL10n.screenSelectMyRequestsTitle) {
            if let requests {
                if requests.isEmpty {
                    SelectEmptyState(icon: .userPlus, title: SL10n.screenSelectMyRequestsEmptyTitle, message: SL10n.screenSelectMyRequestsEmptyMessage)
                        .selectCenteredInScreen()
                } else {
                    section(SL10n.screenSelectMyRequestsWaitingSection, requests: requests.filter(\.isWaiting))
                    section(SL10n.screenSelectMyRequestsResolvedSection, requests: requests.filter { !$0.isWaiting })
                }
            } else if hasFailed {
                SelectEmptyState(icon: .warningCircle, title: SL10n.screenSelectGroupsErrorTitle, message: SL10n.screenSelectGroupsErrorMessage)
                    .selectCenteredInScreen()
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(.top, Spacing.s32)
            }
        }
        .task { await load() }
        .refreshable { await load() }
    }
    
    private var requests: [SelectJoinRequest]? {
        loadedRequests ?? initialRequests
    }
    
    @ViewBuilder
    private func section(_ title: String, requests: [SelectJoinRequest]) -> some View {
        if !requests.isEmpty {
            SelectSectionHeader(title: title)
                .padding(.vertical, Spacing.s4)
            SelectCardRows(data: requests, id: \.group.groupID, row: row)
        }
    }
    
    private func row(_ request: SelectJoinRequest) -> some View {
        // The status goes under the name at the accessibility sizes.
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s8)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
        return Button { onOpen(request.group) } label: {
            layout {
                SelectRemoteImage(url: request.group.cover, name: request.group.name, mediaProvider: mediaProvider, width: 44, height: 44)
                VStack(alignment: .leading, spacing: Spacing.s4) {
                    Text(request.group.name)
                        .font(.select.body)
                        .foregroundStyle(.select.textPrimary)
                    if let reason = request.reason, request.status == .rejected {
                        Text(SL10n.screenSelectGroupReason(SelectModerationReason.localized(reason)))
                            .font(.select.caption)
                            .foregroundStyle(.select.textSecondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(SelectGroupRejoin.statusText(request, now: now))
                    .font(.select.bodySecondaryEmphasis)
                    .foregroundStyle(statusColor(request.status))
                    .multilineTextAlignment(dynamicTypeSize.isAccessibilitySize ? .leading : .trailing)
                    .layoutPriority(1)
            }
            .multilineTextAlignment(.leading)
            .padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    
    private func statusColor(_ status: SelectJoinRequest.Status) -> Color {
        switch status {
        case .knocked, .withdrawn: .select.textSecondary
        case .invited, .joined: .select.accent
        case .rejected: .select.danger
        }
    }
    
    private func load() async {
        switch await apiClient.myRequests() {
        case .success(let requests):
            loadedRequests = requests
        case .failure(let error):
            // Leaving the screen cancels the request, which isn't a failure to show on the way back.
            guard !Task.isCancelled else { return }
            MXLog.error("Failed loading my requests: \(error)")
            hasFailed = true
        }
    }
}

private extension SelectJoinRequest {
    var isWaiting: Bool {
        status == .knocked || status == .invited
    }
}

/// When the user can ask a group again, in words.
enum SelectGroupRejoin {
    /// Whether a request or join is refused until `rejoinAllowedAt`.
    static func isWaiting(until rejoinAllowedAt: Date?, now: Date) -> Bool {
        rejoinAllowedAt.map { $0 > now } ?? false
    }
    
    /// «Отклонён · повторно после 15 дек., 13:00»; without a rejection, e.g. after a removal, «Снова можно после …».
    static func blockedText(until rejoinAllowedAt: Date, status: SelectMyGroupStatus) -> String {
        status == .rejected ? SL10n.screenSelectGroupRejectedUntil(formatted(rejoinAllowedAt)) : SL10n.screenSelectGroupRejoinAfter(formatted(rejoinAllowedAt))
    }
    
    /// The status at the end of a request's row: «Ждёт ответа», «Отклонён до 15 дек., 13:00».
    static func statusText(_ request: SelectJoinRequest, now: Date) -> String {
        switch request.status {
        case .knocked: SL10n.screenSelectMyRequestsStatusWaiting
        case .invited: SL10n.screenSelectGroupJoining
        case .joined: SL10n.screenSelectMyRequestsStatusJoined
        case .withdrawn: SL10n.screenSelectMyRequestsStatusWithdrawn
        case .rejected:
            if let rejoinAllowedAt = request.rejoinAllowedAt, isWaiting(until: rejoinAllowedAt, now: now) {
                SL10n.screenSelectMyRequestsStatusRejectedUntil(formatted(rejoinAllowedAt))
            } else {
                SL10n.commonJoinRequestRejected
            }
        }
    }
    
    private static func formatted(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.abbreviated).hour().minute())
    }
}

// MARK: - Previews

struct SelectMyRequestsScreen_Previews: PreviewProvider, TestablePreview {
    /// 13:30 in any time zone: asking again is possible from 14:30, as in Figma.
    static let now = Calendar.current.startOfDay(for: Date(timeIntervalSince1970: 1_800_014_400)).addingTimeInterval(13.5 * 3600)
    static let catalogue = SelectGroupFixtures.figmaCatalogue
    static let bookClub = SelectGroupSummary(groupID: "nevsky", roomID: "!nevsky:select.test", kind: .closed, name: "Невский книжный клуб",
                                             cityID: "spb", memberCount: 128, myStatus: .joined)
    
    static var previews: some View {
        screen(requests: [request(catalogue[1], .knocked), request(catalogue[3], .knocked),
                          request(catalogue[2], .rejected, rejoinAllowedAt: now.addingTimeInterval(3600)),
                          request(bookClub, .joined)])
            .previewDisplayName("Requests")
        screen(requests: [request(catalogue[2], .rejected, reason: "Нет заполненного профиля", rejoinAllowedAt: now.addingTimeInterval(3600))])
            .previewDisplayName("Rejected with reason")
        screen(requests: [])
            .previewDisplayName("Empty")
    }
    
    static func screen(requests: [SelectJoinRequest]) -> some View {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.myRequestsReturnValue = .success(requests)
        return NavigationStack {
            SelectMyRequestsScreen(apiClient: apiClient, mediaProvider: MediaProviderMock(.init()), now: now,
                                   initialRequests: requests) { _ in }
        }
    }
    
    static func request(_ group: SelectGroupSummary, _ status: SelectJoinRequest.Status, reason: String? = nil, rejoinAllowedAt: Date? = nil) -> SelectJoinRequest {
        SelectJoinRequest(group: group, status: status, reason: reason, updatedAt: now, rejoinAllowedAt: rejoinAllowedAt)
    }
}
