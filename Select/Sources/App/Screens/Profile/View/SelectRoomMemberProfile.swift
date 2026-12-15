//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A member's profile from a room: the Select profile, blocking through the upstream view model.
struct SelectRoomMemberProfile: View {
    @ObservedObject var context: RoomMemberDetailsScreenViewModel.Context
    let runtime: SelectRuntime
    
    var body: some View {
        SelectProfileView(userID: context.viewState.userID,
                          name: context.viewState.memberDetails?.name ?? context.viewState.userID,
                          avatarURL: context.viewState.memberDetails?.avatarURL,
                          mediaProvider: context.mediaProvider,
                          isOwnProfile: context.viewState.isOwnMemberDetails,
                          isBlocked: context.viewState.memberDetails?.isIgnored ?? false,
                          runtime: runtime,
                          onBlock: { context.send(viewAction: .ignoreConfirmed) },
                          onUnblock: { context.send(viewAction: .unignoreConfirmed) })
            .alert(item: $context.alertInfo)
    }
}
