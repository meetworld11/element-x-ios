//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Observation

/// The group catalogue (Figma «Каталог групп»): the groups of the chosen city matching the search, page by page.
@Observable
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
    
    /// The first page of a city and a search.
    struct Page {
        let cityID: String?
        var query = ""
        let groups: [SelectGroupSummary]
    }
    
    @ObservationIgnored private let apiClient: SelectAPIClientProtocol
    @ObservationIgnored private var nextCursor: String?
    /// The list whose next page is loading.
    @ObservationIgnored private var loadingMoreRequest: Request?
    /// The city and the search `groups` are for: loading them again keeps the list instead of the spinner.
    @ObservationIgnored private var loadedRequest: Request?
    
    private struct Request: Equatable {
        let cityID: String?
        let query: String?
    }
    
    /// `page` is what shows before `reload`, for previews.
    init(apiClient: SelectAPIClientProtocol, page: Page? = nil) {
        self.apiClient = apiClient
        if let page {
            query = page.query
            groups = page.groups
            state = .loaded
            loadedRequest = Request(cityID: page.cityID, query: trimmedQuery)
        }
    }
    
    /// Loads the first page for `cityID` and the current query.
    func reload(cityID: String?) async {
        let request = Request(cityID: cityID, query: trimmedQuery)
        if request != loadedRequest || state == .failed {
            state = .loading
        }
        switch await apiClient.groups(cityID: cityID, query: trimmedQuery, cursor: nil, limit: Self.pageSize) {
        case .success(let page):
            groups = page.groups
            nextCursor = page.nextCursor
            loadedRequest = request
            state = .loaded
        case .failure(let error):
            // Leaving the screen cancels the request, which isn't a failure to show on the way back.
            guard !Task.isCancelled else { return }
            MXLog.error("Failed loading the group catalogue: \(error)")
            state = .failed
        }
    }
    
    /// Loads the next page once `group`, the last one, shows.
    func loadMore(after group: SelectGroupSummary) async {
        guard group.groupID == groups.last?.groupID, let request = loadedRequest, let cursor = nextCursor, loadingMoreRequest != request else { return }
        loadingMoreRequest = request
        defer {
            if loadingMoreRequest == request {
                loadingMoreRequest = nil
            }
        }
        // The query on the screen may already be a newer one, which the cursor isn't for.
        guard case let .success(page) = await apiClient.groups(cityID: request.cityID, query: request.query, cursor: cursor, limit: Self.pageSize),
              loadedRequest == request, nextCursor == cursor else { return }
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
