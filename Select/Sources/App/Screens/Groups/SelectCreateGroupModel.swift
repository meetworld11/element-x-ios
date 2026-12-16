//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Observation

/// A new group (Figma «Создание группы»): the server creates the encrypted room and makes the admin a member;
/// the client only says `kind` and the details (AC-C17).
@MainActor @Observable
final class SelectCreateGroupModel {
    enum State: Equatable {
        case editing
        case creating
        case failed
    }
    
    /// How many seconds the server gets to join the admin before the app joins.
    static let joinGracePeriod = 10
    
    var name = ""
    var cityID: String?
    var description = ""
    var kind = SelectGroupKind.open
    var coverData: Data?
    private(set) var state = State.editing
    
    @ObservationIgnored private let apiClient: SelectAPIClientProtocol
    @ObservationIgnored private let groupRooms: SelectGroupRoomsProtocol?
    
    init(apiClient: SelectAPIClientProtocol, groupRooms: SelectGroupRoomsProtocol?) {
        self.apiClient = apiClient
        self.groupRooms = groupRooms
    }
    
    var canCreate: Bool {
        !trimmedName.isEmpty && cityID != nil && state != .creating
    }
    
    /// The backend request for the form.
    func makeRequest(cover: URL?) -> SelectCreateGroupRequest? {
        guard let cityID, !trimmedName.isEmpty else { return nil }
        let description = description.trimmingCharacters(in: .whitespacesAndNewlines)
        return SelectCreateGroupRequest(kind: kind, name: trimmedName, cityID: cityID,
                                        description: description.isEmpty ? nil : description, cover: cover)
    }
    
    /// Creates the group; the ID of its room, joined, or `nil` when that fails.
    func create() async -> String? {
        guard canCreate else { return nil }
        state = .creating
        var cover: URL?
        if let coverData {
            cover = await groupRooms?.uploadCover(coverData)
        }
        guard let request = makeRequest(cover: cover) else { return nil }
        switch await apiClient.createGroup(request) {
        case .success(let created):
            await waitForJoin(created.roomID)
            state = .editing
            return created.roomID
        case .failure(let error):
            MXLog.error("Failed creating a group: \(error)")
            state = .failed
            return nil
        }
    }
    
    /// Back to the form after the alert.
    func dismissFailure() {
        if state == .failed {
            state = .editing
        }
    }
    
    /// The server joins the admin; after the grace period the app joins itself.
    private func waitForJoin(_ roomID: String) async {
        guard let groupRooms else { return }
        for _ in 0..<Self.joinGracePeriod {
            if await groupRooms.isJoined(roomID) {
                return
            }
            try? await Task.sleep(for: .seconds(1))
        }
        _ = await groupRooms.join(roomID)
    }
    
    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
