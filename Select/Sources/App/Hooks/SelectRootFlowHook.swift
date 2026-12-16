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
        case .userSession(let userSession):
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
                                                                                   userSettings: userSession.userSettings)))
            Task { await refreshRole(userID: userID, apiClient: apiClient, role: role) }
            if let contactsStore {
                Task { await SelectDMPolicyModel(apiClient: apiClient, contactsStore: contactsStore, userID: userID).refreshIfNeeded() }
            }
            if let pendingAvatar, pendingAvatar.isPending {
                Task { await pendingAvatar.upload(using: userSession) }
            }
        }
    }
    
    /// The role from the backend, cached for the next launch; a failure keeps the cached one.
    private func refreshRole(userID: String, apiClient: SelectAPIClientProtocol, role: CurrentValueSubject<SelectPlatformRole, Never>) async {
        guard case let .success(profile) = await apiClient.profile(userID: userID) else { return }
        roleCache.setRole(profile.role, for: userID)
        role.send(profile.role)
    }
}
