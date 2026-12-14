//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import SwiftUI

struct SelectPhoneLoginScreenCoordinatorParameters {
    let apiClient: SelectAPIClientProtocol
    let termsURL: URL
}

enum SelectPhoneLoginScreenCoordinatorAction: CustomStringConvertible {
    case codeSent(phoneNumber: SelectPhoneNumber, challenge: SelectOTPChallenge)
    
    var description: String {
        switch self {
        case .codeSent: "codeSent"
        }
    }
}

final class SelectPhoneLoginScreenCoordinator: CoordinatorProtocol {
    /// Internal for the flow tests, which drive the screen through it.
    let viewModel: SelectPhoneLoginScreenViewModel
    private var cancellables = Set<AnyCancellable>()
    
    private let actionsSubject: PassthroughSubject<SelectPhoneLoginScreenCoordinatorAction, Never> = .init()
    var actionsPublisher: AnyPublisher<SelectPhoneLoginScreenCoordinatorAction, Never> {
        actionsSubject.eraseToAnyPublisher()
    }
    
    init(parameters: SelectPhoneLoginScreenCoordinatorParameters) {
        viewModel = SelectPhoneLoginScreenViewModel(apiClient: parameters.apiClient, termsURL: parameters.termsURL)
    }
    
    func start() {
        viewModel.actionsPublisher.sink { [weak self] action in
            switch action {
            case .codeSent(let phoneNumber, let challenge):
                self?.actionsSubject.send(.codeSent(phoneNumber: phoneNumber, challenge: challenge))
            }
        }
        .store(in: &cancellables)
    }
    
    func toPresentable() -> AnyView {
        AnyView(SelectPhoneLoginScreen(context: viewModel.context))
    }
}
