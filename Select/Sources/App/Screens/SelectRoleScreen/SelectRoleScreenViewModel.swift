//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import SwiftUI

typealias SelectRoleScreenViewModelType = StateStoreViewModelV2<SelectRoleScreenViewState, SelectRoleScreenViewAction>

/// «Кто вы?»: the platform role a new user picks; there's no default.
class SelectRoleScreenViewModel: SelectRoleScreenViewModelType {
    private let actionsSubject: PassthroughSubject<SelectRoleScreenViewModelAction, Never> = .init()
    var actionsPublisher: AnyPublisher<SelectRoleScreenViewModelAction, Never> {
        actionsSubject.eraseToAnyPublisher()
    }
    
    init(role: SelectSelfAssignedRole?) {
        super.init(initialViewState: SelectRoleScreenViewState(bindings: .init(role: role)))
    }
    
    override func process(viewAction: SelectRoleScreenViewAction) {
        switch viewAction {
        case .continue:
            guard let role = state.bindings.role else { return }
            actionsSubject.send(.continued(role))
        }
    }
}
