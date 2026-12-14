//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import SwiftUI

enum SelectRoleScreenCoordinatorAction {
    case continued(SelectSelfAssignedRole)
}

final class SelectRoleScreenCoordinator: CoordinatorProtocol {
    /// Internal for the flow tests, which drive the screen through it.
    let viewModel: SelectRoleScreenViewModel
    private var cancellables = Set<AnyCancellable>()
    
    private let actionsSubject: PassthroughSubject<SelectRoleScreenCoordinatorAction, Never> = .init()
    var actionsPublisher: AnyPublisher<SelectRoleScreenCoordinatorAction, Never> {
        actionsSubject.eraseToAnyPublisher()
    }
    
    init(role: SelectSelfAssignedRole?) {
        viewModel = SelectRoleScreenViewModel(role: role)
    }
    
    func start() {
        viewModel.actionsPublisher.sink { [weak self] action in
            switch action {
            case .continued(let role):
                self?.actionsSubject.send(.continued(role))
            }
        }
        .store(in: &cancellables)
    }
    
    func toPresentable() -> AnyView {
        AnyView(SelectRoleScreen(context: viewModel.context))
    }
}
