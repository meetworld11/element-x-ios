//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The «Группы» and «Мои группы» tabs: the catalogue and the admin's groups, with the new group over them.
enum SelectGroupsTab {
    static func makeRoot(runtime: SelectRuntime, context: SelectSessionContext, role: SelectPlatformRole) -> NavigationStackCoordinator {
        let stack = NavigationStackCoordinator()
        let createGroup: (() -> Void)? = if canCreateGroups(role) {
            { [weak stack] in
                presentCreateGroup(runtime: runtime, context: context) { stack?.setFullScreenCoverCoordinator($0) }
            }
        } else {
            nil
        }
        let catalog = SelectGroupsCatalogScreen(runtime: runtime,
                                                catalog: SelectGroupsCatalogModel(apiClient: context.apiClient),
                                                cities: SelectCitiesModel(apiClient: context.apiClient, userID: context.userID),
                                                onCreateGroup: createGroup)
        stack.setRootCoordinator(SelectHostingCoordinator(view: AnyView(catalog)))
        return stack
    }
    
    /// Admins create and run groups; superusers can too.
    static func canCreateGroups(_ role: SelectPlatformRole) -> Bool {
        role == .admin || role == .superuser
    }
    
    /// The admin's «Мои группы» tab: a group opens its management through the room details route, its requests are pushed.
    static func makeMyGroupsRoot(runtime: SelectRuntime, context: SelectSessionContext) -> NavigationStackCoordinator {
        let stack = NavigationStackCoordinator()
        let requests = SelectGroupRequestsModel(groupRooms: context.groupRooms, ownUserID: context.userID)
        let screen = SelectMyGroupsScreen(apiClient: context.apiClient,
                                          mediaProvider: context.mediaProvider,
                                          requests: requests,
                                          cities: SelectCitiesModel(apiClient: context.apiClient, userID: context.userID, persistsSelection: false)) { group in
            runtime.knownGroups[group.roomID] = group
            runtime.openRoute?(.roomDetails(roomID: group.roomID))
        } onOpenRequests: { [weak stack] in
            requests.selectedGroupID = nil
            let screen = SelectGroupRequestsScreen(model: requests, mediaProvider: context.mediaProvider) { userID in
                runtime.openRoute?(.userProfile(userID: userID))
            }
            stack?.push(SelectHostingCoordinator(view: AnyView(screen)))
        } onCreateGroup: { [weak stack] in
            presentCreateGroup(runtime: runtime, context: context) { stack?.setFullScreenCoverCoordinator($0) }
        }
        stack.setRootCoordinator(SelectHostingCoordinator(view: AnyView(screen)))
        return stack
    }
    
    /// «Мои запросы», pushed on the settings: a request opens its group.
    static func makeMyRequests(runtime: SelectRuntime, context: SelectSessionContext) -> SelectHostingCoordinator {
        let screen = SelectMyRequestsScreen(apiClient: context.apiClient,
                                            mediaProvider: context.mediaProvider) { group in
            runtime.knownGroups[group.roomID] = group
            runtime.openRoute?(.room(roomID: group.roomID, via: []))
        }
        return SelectHostingCoordinator(view: AnyView(screen))
    }
    
    /// The new group in a full screen cover of the tab, which `setCover` sets and removes; once created, its chat opens.
    static func presentCreateGroup(runtime: SelectRuntime, context: SelectSessionContext, setCover: @escaping (NavigationStackCoordinator?) -> Void) {
        let cover = NavigationStackCoordinator()
        let model = SelectCreateGroupModel(apiClient: context.apiClient, groupRooms: context.groupRooms)
        let screen = SelectCreateGroupScreen(model: model,
                                             cities: SelectCitiesModel(apiClient: context.apiClient, userID: context.userID, persistsSelection: false),
                                             onCancel: { setCover(nil) },
                                             onCreated: { roomID in
                                                 setCover(nil)
                                                 runtime.openRoute?(.room(roomID: roomID, via: []))
                                             })
        cover.setRootCoordinator(SelectHostingCoordinator(view: AnyView(screen)))
        setCover(cover)
    }
}
