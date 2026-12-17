//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import SwiftUI

/// The recovery key screen of `RecoveryKeyScreenHook`: the upstream view model with the Select view.
final class SelectRecoveryKeyScreenCoordinator: SecureBackupRecoveryKeyCoordinatorProtocol {
    /// Internal for the tests, which drive the screen through it.
    let viewModel: SecureBackupRecoveryKeyScreenViewModel
    private let userIndicatorController: UserIndicatorControllerProtocol
    private let runtime: SelectRuntime
    private var cancellables = Set<AnyCancellable>()
    
    private let actionsSubject: PassthroughSubject<SecureBackupRecoveryKeyScreenCoordinatorAction, Never> = .init()
    var actions: AnyPublisher<SecureBackupRecoveryKeyScreenCoordinatorAction, Never> {
        actionsSubject.eraseToAnyPublisher()
    }
    
    init(parameters: SecureBackupRecoveryKeyScreenCoordinatorParameters, isCheckingKey: Bool, runtime: SelectRuntime) {
        self.runtime = runtime
        userIndicatorController = parameters.userIndicatorController
        viewModel = SecureBackupRecoveryKeyScreenViewModel(secureBackupController: parameters.secureBackupController,
                                                           userIndicatorController: parameters.userIndicatorController,
                                                           isModallyPresented: parameters.isModallyPresented,
                                                           isCheckingKey: isCheckingKey || parameters.isCheckingKey,
                                                           presentationContext: parameters.presentationContext)
    }
    
    func start() {
        viewModel.actions.sink { [weak self] action in
            switch action {
            case .complete:
                self?.actionsSubject.send(.complete)
            }
        }
        .store(in: &cancellables)
    }
    
    func toPresentable() -> AnyView {
        AnyView(SelectRecoveryKeyScreen(context: viewModel.context) { [weak self] in self?.copyKey() }
            .onAppear { [runtime] in runtime.isShowingRecoveryKey = true }
            .onDisappear { [runtime] in runtime.isShowingRecoveryKey = false })
    }
    
    /// Copies the new key, after which the user can finish.
    func copyKey() {
        UIPasteboard.general.string = viewModel.context.viewState.recoveryKey
        userIndicatorController.submitIndicator(UserIndicator(title: SL10n.screenSelectRecoveryKeyCopied))
        viewModel.context.send(viewAction: .keySaved)
    }
}

/// Shows the Select recovery key screen wherever upstream asks `UserHooks.recoveryKeyScreenHook`.
struct SelectRecoveryKeyScreenHook: RecoveryKeyScreenHookProtocol {
    let runtime: SelectRuntime
    
    func makeCoordinator(parameters: SecureBackupRecoveryKeyScreenCoordinatorParameters, isCheckingKey: Bool) -> any SecureBackupRecoveryKeyCoordinatorProtocol {
        SelectRecoveryKeyScreenCoordinator(parameters: parameters, isCheckingKey: isCheckingKey, runtime: runtime)
    }
}
