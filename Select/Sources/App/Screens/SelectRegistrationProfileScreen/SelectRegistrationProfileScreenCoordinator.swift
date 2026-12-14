//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import SwiftUI

struct SelectRegistrationProfileScreenCoordinatorParameters {
    let token: SelectRegistrationToken
    let role: SelectSelfAssignedRole
    let apiClient: SelectAPIClientProtocol
    let sessionLoginService: SelectSessionLoginServiceProtocol
    let termsURL: URL
}

enum SelectRegistrationProfileScreenCoordinatorAction: CustomStringConvertible {
    case signedIn(UserSessionProtocol, avatar: Data?)
    case registrationExpired
    
    var description: String {
        switch self {
        case .signedIn: "signedIn"
        case .registrationExpired: "registrationExpired"
        }
    }
}

final class SelectRegistrationProfileScreenCoordinator: CoordinatorProtocol {
    /// Internal for the flow tests, which drive the screen through it.
    let viewModel: SelectRegistrationProfileScreenViewModel
    private var cancellables = Set<AnyCancellable>()
    
    private let actionsSubject: PassthroughSubject<SelectRegistrationProfileScreenCoordinatorAction, Never> = .init()
    var actionsPublisher: AnyPublisher<SelectRegistrationProfileScreenCoordinatorAction, Never> {
        actionsSubject.eraseToAnyPublisher()
    }
    
    init(parameters: SelectRegistrationProfileScreenCoordinatorParameters) {
        viewModel = SelectRegistrationProfileScreenViewModel(token: parameters.token,
                                                             role: parameters.role,
                                                             apiClient: parameters.apiClient,
                                                             sessionLoginService: parameters.sessionLoginService,
                                                             termsURL: parameters.termsURL)
    }
    
    func start() {
        viewModel.actionsPublisher.sink { [weak self] action in
            switch action {
            case .signedIn(let userSession, let avatar):
                self?.actionsSubject.send(.signedIn(userSession, avatar: avatar))
            case .registrationExpired:
                self?.actionsSubject.send(.registrationExpired)
            }
        }
        .store(in: &cancellables)
    }
    
    func toPresentable() -> AnyView {
        AnyView(SelectRegistrationProfileScreen(context: viewModel.context))
    }
}
