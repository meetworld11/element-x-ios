//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import SwiftUI

struct SelectOTPScreenCoordinatorParameters {
    let phoneNumber: SelectPhoneNumber
    let challenge: SelectOTPChallenge
    let apiClient: SelectAPIClientProtocol
    let sessionLoginService: SelectSessionLoginServiceProtocol
}

enum SelectOTPScreenCoordinatorAction: CustomStringConvertible {
    case signedIn(UserSessionProtocol)
    case register(SelectRegistrationToken)
    case accountBlocked
    case back
    
    var description: String {
        switch self {
        case .signedIn: "signedIn"
        case .register: "register"
        case .accountBlocked: "accountBlocked"
        case .back: "back"
        }
    }
}

final class SelectOTPScreenCoordinator: CoordinatorProtocol {
    /// Internal for the flow tests, which drive the screen through it.
    let viewModel: SelectOTPScreenViewModel
    private var cancellables = Set<AnyCancellable>()
    
    private let actionsSubject: PassthroughSubject<SelectOTPScreenCoordinatorAction, Never> = .init()
    var actionsPublisher: AnyPublisher<SelectOTPScreenCoordinatorAction, Never> {
        actionsSubject.eraseToAnyPublisher()
    }
    
    init(parameters: SelectOTPScreenCoordinatorParameters) {
        viewModel = SelectOTPScreenViewModel(phoneNumber: parameters.phoneNumber,
                                             challenge: parameters.challenge,
                                             apiClient: parameters.apiClient,
                                             sessionLoginService: parameters.sessionLoginService)
    }
    
    func start() {
        viewModel.actionsPublisher.sink { [weak self] action in
            guard let self else { return }
            switch action {
            case .signedIn(let userSession):
                actionsSubject.send(.signedIn(userSession))
            case .register(let token):
                actionsSubject.send(.register(token))
            case .accountBlocked:
                actionsSubject.send(.accountBlocked)
            }
        }
        .store(in: &cancellables)
    }
    
    func toPresentable() -> AnyView {
        AnyView(SelectOTPScreen(context: viewModel.context) { [weak self] in
            self?.actionsSubject.send(.back)
        })
    }
}
