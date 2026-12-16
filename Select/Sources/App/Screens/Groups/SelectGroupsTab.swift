//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The «Группы» tab: the catalogue, with «Мои запросы» pushed and the new group as a sheet.
@MainActor
enum SelectGroupsTab {
    static func makeRoot(runtime: SelectRuntime, context: SelectSessionContext) -> NavigationStackCoordinator {
        let stack = NavigationStackCoordinator()
        let createGroup: (() -> Void)? = if canCreateGroups(context.role.value) {
            { [weak stack] in
                guard let stack else { return }
                presentCreateGroup(on: stack, runtime: runtime, context: context)
            }
        } else {
            nil
        }
        let catalog = SelectGroupsCatalogScreen(runtime: runtime,
                                                catalog: SelectGroupsCatalogModel(apiClient: context.apiClient),
                                                cities: SelectCitiesModel(apiClient: context.apiClient, userID: context.userID),
                                                onCreateGroup: createGroup) { [weak stack] in
            stack?.push(SelectHostingCoordinator(view: AnyView(myRequests(runtime: runtime, context: context))))
        }
        stack.setRootCoordinator(SelectHostingCoordinator(view: AnyView(catalog)))
        return stack
    }
    
    /// Admins create and run groups; superusers can too.
    static func canCreateGroups(_ role: SelectPlatformRole) -> Bool {
        role == .admin || role == .superuser
    }
    
    private static func myRequests(runtime: SelectRuntime, context: SelectSessionContext) -> some View {
        SelectMyRequestsScreen(apiClient: context.apiClient, mediaProvider: context.mediaProvider) { group in
            runtime.knownGroups[group.roomID] = group
            runtime.openRoute?(.room(roomID: group.roomID, via: []))
        }
    }
    
    /// The admin's «Мои группы» tab: a group opens its management through the room details route.
    static func makeMyGroupsRoot(runtime: SelectRuntime, context: SelectSessionContext) -> NavigationStackCoordinator {
        let stack = NavigationStackCoordinator()
        let screen = SelectMyGroupsScreen(apiClient: context.apiClient,
                                          mediaProvider: context.mediaProvider,
                                          cities: SelectCitiesModel(apiClient: context.apiClient, userID: context.userID, persistsSelection: false)) { group in
            runtime.knownGroups[group.roomID] = group
            runtime.openRoute?(.roomDetails(roomID: group.roomID))
        } onCreateGroup: { [weak stack] in
            guard let stack else { return }
            presentCreateGroup(on: stack, runtime: runtime, context: context)
        }
        stack.setRootCoordinator(SelectHostingCoordinator(view: AnyView(screen)))
        return stack
    }
    
    private static func presentCreateGroup(on stack: NavigationStackCoordinator, runtime: SelectRuntime, context: SelectSessionContext) {
        let sheet = NavigationStackCoordinator()
        let model = SelectCreateGroupModel(apiClient: context.apiClient, groupRooms: context.groupRooms)
        let screen = SelectCreateGroupScreen(model: model,
                                             cities: SelectCitiesModel(apiClient: context.apiClient, userID: context.userID, persistsSelection: false),
                                             onCancel: { [weak stack] in stack?.setSheetCoordinator(nil) },
                                             onCreated: { [weak stack] roomID in
                                                 stack?.setSheetCoordinator(nil)
                                                 runtime.openRoute?(.room(roomID: roomID, via: []))
                                             })
        sheet.setRootCoordinator(SelectHostingCoordinator(view: AnyView(screen)))
        stack.setSheetCoordinator(sheet)
    }
}
