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
    /// Opens the new group over the chats, set by the tabs hook for the session.
    @ObservationIgnored var createGroup: (() -> Void)?
    /// Opens «Мои запросы» from the settings, set by the tabs hook for the session.
    @ObservationIgnored var openMyRequests: (() -> Void)?
    /// Rebuilds the home tabs when the role changes, set by the tabs hook for the session.
    @ObservationIgnored var roleObserver: AnyCancellable?
    /// Whether the recovery key is on screen: nothing may cover it.
    var isShowingRecoveryKey = false
    /// The members' power levels of the rooms whose timeline is open, by room ID: the role badges.
    var roomPowerLevels: [String: [String: Int64]] = [:]
    /// The platform roles of the people who write in groups: the Manager badge and «Написать лично».
    private(set) var senderRoles = SelectSenderRoles()
    /// The Select groups from the backend's lists, by room ID: their city and type in the chat list, their details on the join screen.
    var knownGroups: [String: SelectGroupSummary] = [:]
    /// The city names by ID, once a screen with cities loaded them: the groups carry only the ID.
    var cityNames: [String: String] = [:]
    /// The group room to join once its join screen shows («Вступить» on a catalogue card).
    @ObservationIgnored var pendingJoinRoomID: String?
    /// The message complaint the open chat shows.
    var reportTarget: SelectReportTarget?
    @ObservationIgnored private var sessionTasks: [Task<Void, Never>] = []
    
    func startSession(_ context: SelectSessionContext) {
        cancelSessionTasks()
        sessionContext = context
    }
    
    /// Runs the operation until it ends or the session does.
    func runInSession(_ operation: @escaping @MainActor () async -> Void) {
        sessionTasks.append(Task { await operation() })
    }
    
    func endSession() {
        cancelSessionTasks()
        sessionContext = nil
        selectTab = nil
        openRoute = nil
        createGroup = nil
        openMyRequests = nil
        roleObserver = nil
        isShowingRecoveryKey = false
        roomPowerLevels = [:]
        senderRoles = SelectSenderRoles()
        knownGroups = [:]
        pendingJoinRoomID = nil
    }
    
    private func cancelSessionTasks() {
        sessionTasks.forEach { $0.cancel() }
        sessionTasks = []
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
    /// The names and photos of people the backend gives only by nick or user ID.
    var userProfiles = SelectUserProfiles()
    /// `nil` without a live session, e.g. in previews.
    var blockedUsers: SelectBlockedUsersProtocol?
}
