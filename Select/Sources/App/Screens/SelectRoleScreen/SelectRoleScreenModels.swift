//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

enum SelectRoleScreenViewModelAction {
    case continued(SelectSelfAssignedRole)
}

struct SelectRoleScreenViewState: BindableState {
    var bindings: SelectRoleScreenViewStateBindings
    
    var canContinue: Bool {
        bindings.role != nil
    }
}

struct SelectRoleScreenViewStateBindings {
    var role: SelectSelfAssignedRole?
}

enum SelectRoleScreenViewAction {
    case `continue`
}

extension SelectSelfAssignedRole {
    var title: String {
        switch self {
        case .model: SL10n.commonRoleModel
        case .manager: SL10n.commonRoleManager
        case .admin: SL10n.commonRoleAdmin
        }
    }
    
    /// What the role sees in the app, for «Кто вы?».
    var summary: String {
        switch self {
        case .model: SL10n.screenSelectRoleModelSummary
        case .manager: SL10n.screenSelectRoleManagerSummary
        case .admin: SL10n.screenSelectRoleAdminSummary
        }
    }
    
    var icon: SelectIcon {
        switch self {
        case .model: .camera
        case .manager: .briefcase
        case .admin: .shieldCheck
        }
    }
    
    /// The colour of the icon's tile.
    var tint: SelectTint {
        switch self {
        case .model: .pink
        case .manager: .blue
        case .admin: .green
        }
    }
}
