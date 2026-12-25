//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The user's requests to join closed groups (`GET /me/requests`): the ones waiting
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
            SelectCardRows(data: requests, id: \.group.groupID, dividerInset: Spacing.s16 + 44 + Spacing.s12, row: row)
        }
    }
    
    private func row(_ request: SelectJoinRequest) -> some View {
        // At the accessibility sizes the cover would leave no room for the text beside it.
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout = isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s8)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
        return Button { onOpen(request.group) } label: {
            layout {
                SelectRemoteImage(url: request.group.cover, name: request.group.name, mediaProvider: mediaProvider, width: 44, height: 44, isGroup: true)
                VStack(alignment: .leading, spacing: Spacing.s2) {
                    Text(request.group.name)
                        .font(.select.body)
                        .foregroundStyle(.select.textPrimary)
                    Text(SelectGroupRejoin.statusText(request, now: now))
                        .font(.select.caption)
                        .foregroundStyle(request.status == .rejected ? .select.danger : .select.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if !isStacked {
                    SelectIconView(.caretRight, size: 16)
                        .foregroundStyle(.select.textSecondary)
                }
            }
            .multilineTextAlignment(.leading)
            .padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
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
    
    /// «Повторить можно после 15 дек., 13:00».
    static func retryText(after rejoinAllowedAt: Date) -> String {
        SL10n.screenSelectGroupRejoinAfter(formatted(rejoinAllowedAt))
    }
    
    /// The status under a request's group: «Ждёт ответа», «Отклонён, снова после 15 дек., 13:00», or with the admin's reason in between.
    static func statusText(_ request: SelectJoinRequest, now: Date) -> String {
        switch request.status {
        case .knocked: SL10n.screenSelectMyRequestsStatusWaiting
        case .invited: SL10n.screenSelectGroupJoining
        case .joined: SL10n.screenSelectMyRequestsStatusJoined
        case .withdrawn: SL10n.screenSelectMyRequestsStatusWithdrawn
        case .rejected: rejectedText(reason: request.reason.map(SelectModerationReason.localized),
                                     rejoinAllowedAt: isWaiting(until: request.rejoinAllowedAt, now: now) ? request.rejoinAllowedAt : nil)
        }
    }
    
    private static func rejectedText(reason: String?, rejoinAllowedAt: Date?) -> String {
        switch (reason, rejoinAllowedAt.map(formatted)) {
        case (nil, nil): SL10n.commonJoinRequestRejected
        case (nil, let date?): SL10n.screenSelectMyRequestsStatusRejectedUntil(date)
        case (let reason?, nil): SL10n.screenSelectMyRequestsStatusRejectedReason(reason)
        case (let reason?, let date?): SL10n.screenSelectMyRequestsStatusRejectedReason(reason) + "\n" + SL10n.screenSelectMyRequestsStatusRetryAfter(date)
        }
    }
    
    private static func formatted(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.abbreviated).hour().minute())
    }
}

// MARK: - Previews

struct SelectMyRequestsScreen_Previews: PreviewProvider, TestablePreview {
    /// 13:30 in any time zone: asking again is possible from 14:30.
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
