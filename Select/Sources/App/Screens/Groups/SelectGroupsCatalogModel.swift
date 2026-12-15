//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Observation

/// The group catalogue (Figma «Каталог групп»): the groups of the chosen city matching the search, page by page.
@MainActor @Observable
final class SelectGroupsCatalogModel {
    enum State: Equatable {
        case loading
        case loaded
        case failed
    }
    
    static let pageSize = 30
    
    private(set) var groups: [SelectGroupSummary] = []
    private(set) var state = State.loading
    var query = ""
    
    @ObservationIgnored private let apiClient: SelectAPIClientProtocol
    @ObservationIgnored private var nextCursor: String?
    @ObservationIgnored private var isLoadingMore = false
    
    init(apiClient: SelectAPIClientProtocol) {
        self.apiClient = apiClient
    }
    
    /// Loads the first page for `cityID` and the current query.
    func reload(cityID: String?) async {
        state = .loading
        switch await apiClient.groups(cityID: cityID, query: trimmedQuery, cursor: nil, limit: Self.pageSize) {
        case .success(let page):
            groups = page.groups
            nextCursor = page.nextCursor
            state = .loaded
        case .failure(let error):
            MXLog.error("Failed loading the group catalogue: \(error)")
            state = .failed
        }
    }
    
    /// Loads the next page once `group`, the last one, shows.
    func loadMore(after group: SelectGroupSummary, cityID: String?) async {
        guard group.groupID == groups.last?.groupID, let cursor = nextCursor, !isLoadingMore else { return }
        isLoadingMore = true
        defer { isLoadingMore = false }
        guard case let .success(page) = await apiClient.groups(cityID: cityID, query: trimmedQuery, cursor: cursor, limit: Self.pageSize) else { return }
        groups += page.groups.filter { new in !groups.contains { $0.groupID == new.groupID } }
        nextCursor = page.nextCursor
    }
    
    private var trimmedQuery: String? {
        let query = query.trimmingCharacters(in: .whitespaces)
        return query.isEmpty ? nil : query
    }
}

extension SelectGroupSummary {
    /// The catalogue card's button for the user's status.
    var cardStatus: SelectGroupCard.Status {
        switch myStatus {
        case .joined: .open
        case .knocked, .invited: .requested
        case .rejected, .removed: .rejected
        case .none, .withdrawn: kind == .open ? .join : .request
        }
    }
    
    /// «Открытая · 1 548 участников».
    var cardDetails: String {
        let kindTitle = kind == .open ? SL10n.screenSelectGroupKindOpen : SL10n.screenSelectGroupKindClosed
        return "\(kindTitle) · \(SL10n.screenSelectGroupMembers(memberCount))"
    }
}
