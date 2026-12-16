//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import Foundation
import Observation

/// Select's own app state that upstream knows nothing about, shared by our hooks and views.
@Observable
final class SelectRuntime {
    /// The signed-in session, `nil` while the app is in authentication.
    private(set) var sessionContext: SelectSessionContext?
    /// Switches the home tabs, set by the tabs hook for the session.
    @ObservationIgnored var selectTab: ((SelectTabKind) -> Void)?
    /// Navigates the session like a deep link, set by the tabs hook for the session.
    @ObservationIgnored var openRoute: ((AppRoute) -> Void)?
    /// The members' power levels of the rooms whose timeline is open, by room ID: the role badges.
    var roomPowerLevels: [String: [String: Int64]] = [:]
    /// The platform roles of the people who write in groups: the Manager badge and «Написать лично».
    private(set) var senderRoles = SelectSenderRoles()
    /// The Select groups the user opened from our lists, by room ID: the join screen shows their backend details.
    @ObservationIgnored var knownGroups: [String: SelectGroupSummary] = [:]
    /// The city names by ID, once a screen with cities loaded them: the groups carry only the ID.
    var cityNames: [String: String] = [:]
    /// The group room to join once its join screen shows («Вступить» on a catalogue card).
    @ObservationIgnored var pendingJoinRoomID: String?
    /// The message complaint the open chat shows.
    var reportTarget: SelectReportTarget?
    
    func startSession(_ context: SelectSessionContext) {
        sessionContext = context
    }
    
    func endSession() {
        sessionContext = nil
        selectTab = nil
        openRoute = nil
        roomPowerLevels = [:]
        senderRoles = SelectSenderRoles()
        knownGroups = [:]
        pendingJoinRoomID = nil
    }
}

/// Per-session Select data. Grows with the platform role (P4.1).
struct SelectSessionContext {
    let userID: String
    /// The backend client authorised as this user.
    let apiClient: SelectAPIClientProtocol
    /// Loads the group covers of the backend's lists.
    var mediaProvider: MediaProviderProtocol?
    /// The verification and recovery key state, for the mandatory recovery key gate.
    var sessionSecurityState = CurrentValuePublisher<SessionSecurityState, Never>(.init(verificationState: .verified, recoveryState: .enabled))
    /// The platform role: the cached value first, then the backend's.
    var role = CurrentValueSubject<SelectPlatformRole, Never>(.model)
    /// Muting chats from the chat list.
    var notificationSettings: NotificationSettingsProxyProtocol?
    /// Finds or creates the direct chat with someone, for «Написать лично».
    var directChats: SelectDirectChatsProtocol?
    /// Joins group rooms and uploads covers.
    var groupRooms: SelectGroupRoomsProtocol?
}
