//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Observation

/// The join requests of every closed group the admin runs: the counts in
/// «Мои группы» and the list with a filter by group. Each group answers them as on its own management screen.
@Observable
final class SelectGroupRequestsModel {
    struct Group: Identifiable {
        let summary: SelectGroupSummary
        let management: SelectGroupManagementModel
        
        var id: String {
            summary.groupID
        }
    }
    
    /// A request with its group: a person may ask to join several.
    struct Item: Identifiable {
        let group: Group
        let request: SelectGroupManagementModel.Request
        
        var id: String {
            "\(group.id) \(request.id)"
        }
    }
    
    private(set) var groups: [Group]
    /// The group the list is filtered by, `nil` for all of them.
    var selectedGroupID: String?
    
    @ObservationIgnored private let groupRooms: SelectGroupRoomsProtocol?
    @ObservationIgnored private let ownUserID: String
    
    /// `groups` are what shows before `load`, for previews.
    init(groupRooms: SelectGroupRoomsProtocol?, ownUserID: String, groups: [Group] = []) {
        self.groupRooms = groupRooms
        self.ownUserID = ownUserID
        self.groups = groups
    }
    
    /// The requests of the chosen group or of all, group by group: upstream gives their time only as text.
    var items: [Item] {
        groups
            .filter { selectedGroupID == nil || $0.id == selectedGroupID }
            .flatMap { group in group.management.requests.map { Item(group: group, request: $0) } }
    }
    
    var isWorking: Bool {
        groups.contains { $0.management.isWorking }
    }
    
    var hasFailed: Bool {
        groups.contains { $0.management.hasFailed }
    }
    
    /// In every group, whatever the filter.
    var requestCount: Int {
        groups.reduce(0) { $0 + $1.management.requests.count }
    }
    
    func requestCount(of groupID: String) -> Int {
        groups.first { $0.id == groupID }?.management.requests.count ?? 0
    }
    
    /// Follows the requests of `summaries`; the groups already followed keep their rooms unless `isRefreshing`.
    func load(_ summaries: [SelectGroupSummary], isRefreshing: Bool = false) async {
        // Nobody asks to join an open group.
        let closedGroups = summaries.filter { $0.kind == .closed }
        var managements: [String: SelectGroupManagementModel] = isRefreshing ? [:] : Dictionary(groups.map { ($0.id, $0.management) }) { first, _ in first }
        for summary in closedGroups where managements[summary.groupID] == nil {
            // Leaving the screen cancels the load; the next one starts over.
            guard !Task.isCancelled else { return }
            guard let room = await groupRooms?.room(summary.roomID) else {
                MXLog.error("No room for the join requests of the group \(summary.groupID)")
                continue
            }
            guard !Task.isCancelled else { return }
            let management = SelectGroupManagementModel(roomProxy: room, ownUserID: ownUserID, apiClient: nil, group: summary, groupRooms: groupRooms)
            management.followRequests()
            managements[summary.groupID] = management
        }
        guard !Task.isCancelled else { return }
        groups = closedGroups.compactMap { summary in
            managements[summary.groupID].map { Group(summary: summary, management: $0) }
        }
        if let selectedGroupID, !groups.contains(where: { $0.id == selectedGroupID }) {
            self.selectedGroupID = nil
        }
    }
    
    func accept(_ item: Item) async {
        await item.group.management.accept(item.request)
    }
    
    func decline(_ item: Item, reason: String) async {
        await item.group.management.decline(item.request, reason: reason)
    }
    
    /// After the alert.
    func dismissFailure() {
        groups.forEach { $0.management.dismissFailure() }
    }
}
