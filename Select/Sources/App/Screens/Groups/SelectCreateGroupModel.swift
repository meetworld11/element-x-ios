//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Observation

/// A new group (Figma «Создание группы»): the server creates the encrypted room and makes the admin a member;
/// the client only says `kind` and the details (AC-C17).
@Observable
final class SelectCreateGroupModel {
    enum State: Equatable {
        case editing
        case creating
        case failed
    }
    
    /// How many times, a second apart, the app checks whether the server joined the admin before it joins itself.
    static let joinCheckCount = 10
    
    var name = ""
    var cityID: String?
    var description = ""
    var kind = SelectGroupKind.open
    var coverData: Data?
    private(set) var state = State.editing
    
    @ObservationIgnored private let apiClient: SelectAPIClientProtocol
    @ObservationIgnored private let groupRooms: SelectGroupRoomsProtocol?
    @ObservationIgnored private let joinCheckInterval: Duration
    
    init(apiClient: SelectAPIClientProtocol, groupRooms: SelectGroupRoomsProtocol?, joinCheckInterval: Duration = .seconds(1)) {
        self.apiClient = apiClient
        self.groupRooms = groupRooms
        self.joinCheckInterval = joinCheckInterval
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
        // The form as it is now, before anything is awaited.
        guard canCreate, var request = makeRequest(cover: nil) else { return nil }
        state = .creating
        if let coverData {
            request.cover = await groupRooms?.uploadCover(coverData)
        }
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
    
    /// The server joins the admin; if it takes too long, the app joins itself.
    private func waitForJoin(_ roomID: String) async {
        guard let groupRooms else { return }
        for _ in 0..<Self.joinCheckCount {
            if await groupRooms.isJoined(roomID) {
                return
            }
            try? await Task.sleep(for: joinCheckInterval)
        }
        _ = await groupRooms.join(roomID)
    }
    
    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
