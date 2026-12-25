//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine

/// Keeps `SelectRuntime` in step with the root flow: fills the session context before any session UI is built
/// and clears it when the app goes back to authentication.
struct SelectRootFlowHook: RootFlowHookProtocol {
    let runtime: SelectRuntime
    let apiClientFactory: SelectAPIClientFactory
    var pendingAvatar: SelectPendingAvatar?
    var roleCache = SelectRoleCache.live
    /// The address book «Только контакты» is matched with.
    var contactsStore: SelectContactsStoreProtocol?
    
    func configure(for state: RootFlowHookState) {
        switch state {
        case .authentication:
            runtime.endSession()
            // A photo that never uploaded must not become the avatar of the next user.
            pendingAvatar?.forget()
        case .userSession(let userSession):
            // Select has no analytics: without an answer the onboarding would show the upstream prompt. Not in the
            // settings hook, as a fresh install resets the settings after it.
            userSession.userSettings.app.analyticsConsentState = .optedOut
            let userID = userSession.clientProxy.userID
            let apiClient = apiClientFactory.makeClient(userID)
            let role = CurrentValueSubject<SelectPlatformRole, Never>(roleCache.role(for: userID) ?? .model)
            runtime.startSession(SelectSessionContext(userID: userID,
                                                      apiClient: apiClient,
                                                      mediaProvider: userSession.mediaProvider,
                                                      sessionSecurityState: userSession.sessionSecurityStatePublisher,
                                                      role: role,
                                                      notificationSettings: userSession.clientProxy.notificationSettings,
                                                      directChats: SelectDirectChats(clientProxy: userSession.clientProxy,
                                                                                     startChatScreenHook: userSession.userHooks.startChatScreenHook),
                                                      groupRooms: SelectGroupRooms(clientProxy: userSession.clientProxy,
                                                                                   userSettings: userSession.userSettings),
                                                      userProfiles: SelectUserProfiles(clientProxy: userSession.clientProxy),
                                                      blockedUsers: SelectBlockedUsers(clientProxy: userSession.clientProxy)))
            runtime.runInSession { await refreshRole(userID: userID, apiClient: apiClient, role: role) }
            runtime.runInSession { await Self.publishEmptyRoomList(of: userSession.clientProxy.roomSummaryProvider) }
            if let contactsStore {
                runtime.runInSession { await SelectDMPolicyModel(apiClient: apiClient, contactsStore: contactsStore, userID: userID).refreshIfNeeded() }
            }
            if let pendingAvatar, pendingAvatar.isPending {
                runtime.runInSession { await pendingAvatar.upload(using: userSession) }
            }
        }
    }
    
    /// Publishes the room list of an account without rooms once it has loaded, so the user can open their first room.
    @MainActor
    static func publishEmptyRoomList(of provider: RoomSummaryProviderProtocol) async {
        for await state in provider.statePublisher.values where state.isLoaded {
            if state.totalNumberOfRooms == 0 {
                // `ClientProxy` sets up its room lookup on the first list published after loading, and an empty list
                // publishes nothing: opening a group waited forever. Changing the filter and back publishes it.
                provider.setFilter(.excludeAll)
                provider.setFilter(.all(filters: []))
            }
            return
        }
    }
    
    /// The role from the backend, cached for the next launch; a failure keeps the cached one.
    private func refreshRole(userID: String, apiClient: SelectAPIClientProtocol, role: CurrentValueSubject<SelectPlatformRole, Never>) async {
        guard case let .success(profile) = await apiClient.profile(userID: userID), !Task.isCancelled else { return }
        roleCache.setRole(profile.role, for: userID)
        role.send(profile.role)
    }
}
