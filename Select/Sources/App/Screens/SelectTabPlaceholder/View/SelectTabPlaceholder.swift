//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The root of a Select tab whose screens come in a later step (groups P4.3, my groups P4.4, management P4.5):
/// the tab's empty state from Figma.
struct SelectTabPlaceholder: View {
    let kind: SelectTabKind
    
    var body: some View {
        VStack(spacing: 0) {
            SelectNavigationBar(style: .largeTitle(title, action: nil))
            SelectEmptyState(icon: icon, title: emptyTitle, message: emptyMessage)
                .frame(maxHeight: .infinity)
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }
    
    static func makeRoot(_ kind: SelectTabKind) -> NavigationStackCoordinator {
        let stack = NavigationStackCoordinator()
        stack.setRootCoordinator(SelectHostingCoordinator(view: AnyView(SelectTabPlaceholder(kind: kind))))
        return stack
    }
    
    private var title: String {
        kind.makeDetails().title
    }
    
    private var icon: SelectIcon {
        switch kind {
        case .groups: .houseLine
        case .myGroups: .archive
        case .management: .squaresFour
        case .chats, .settings: .chatsCircle
        }
    }
    
    private var emptyTitle: String {
        switch kind {
        case .groups: SL10n.screenSelectGroupsEmptyTitle
        case .myGroups: SL10n.screenSelectMyGroupsEmptyTitle
        case .management, .chats, .settings: kind.makeDetails().title
        }
    }
    
    private var emptyMessage: String {
        switch kind {
        case .groups: SL10n.screenSelectGroupsEmptyMessage
        case .myGroups: SL10n.screenSelectMyGroupsEmptyMessage
        case .management, .chats, .settings: ""
        }
    }
}

// MARK: - Previews

struct SelectTabPlaceholder_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        SelectTabPlaceholder(kind: .groups)
            .previewDisplayName("Groups")
        SelectTabPlaceholder(kind: .myGroups)
            .previewDisplayName("My groups")
    }
}
