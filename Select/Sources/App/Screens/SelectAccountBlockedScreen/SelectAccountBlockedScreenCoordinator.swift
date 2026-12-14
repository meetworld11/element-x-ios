//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import SwiftUI

enum SelectAccountBlockedScreenCoordinatorAction {
    /// Back to the phone screen, e.g. to sign in with another number.
    case signOut
}

/// «Аккаунт заблокирован»: a static screen without a view model.
final class SelectAccountBlockedScreenCoordinator: CoordinatorProtocol {
    private let links: SelectLinks
    
    private let actionsSubject: PassthroughSubject<SelectAccountBlockedScreenCoordinatorAction, Never> = .init()
    var actionsPublisher: AnyPublisher<SelectAccountBlockedScreenCoordinatorAction, Never> {
        actionsSubject.eraseToAnyPublisher()
    }
    
    init(links: SelectLinks) {
        self.links = links
    }
    
    func signOut() {
        actionsSubject.send(.signOut)
    }
    
    func toPresentable() -> AnyView {
        AnyView(SelectAccountBlockedScreen(supportURL: links.support, termsURL: links.terms) { [weak self] in
            self?.signOut()
        })
    }
}
