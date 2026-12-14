//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import SwiftUI

/// The app root for Select accessibility tests: shows each preview of one Select `TestablePreview`
/// and talks to the upstream `AccessibilityTests` runner through `UITestsSignalling`.
final class SelectAccessibilityTestsAppCoordinator: AppCoordinatorProtocol {
    let windowManager: SecureWindowManagerProtocol
    
    private let previewsWrapper: PreviewsWrapper
    private var cancellables = Set<AnyCancellable>()
    
    init(previewName: String, appDelegate: AppDelegate) {
        windowManager = WindowManager(appDelegate: appDelegate)
        UIView.setAnimationsEnabled(false)
        MXLog.configure(currentTarget: "select-accessibility-tests")
        // The test host never calls setUp(), so the root applies the theme itself.
        SelectTheme.apply()
        
        guard let previewType = SelectTestablePreviewsDictionary.dictionary[previewName] else {
            fatalError("Unknown Select preview \(previewName)")
        }
        previewsWrapper = PreviewsWrapper(name: previewName, previews: previewType._allPreviews)
        
        setUpSignalling()
    }
    
    func start() { }
    
    func toPresentable() -> AnyView {
        AnyView(PreviewsWrapperView(wrapper: previewsWrapper))
    }
    
    func handleDeepLink(_ url: URL, isExternalURL: Bool, windowType: SecondaryWindowType?) -> Bool {
        fatalError("Not implemented.")
    }
    
    func handleAppRoute(_ appRoute: AppRoute, windowType: SecondaryWindowType?) {
        fatalError("Not implemented.")
    }
    
    func handlePotentialPhishingAttempt(url: URL, openURLAction: @escaping (URL) -> Void) -> Bool {
        fatalError("Not implemented.")
    }
    
    func handleUserActivity(_ userActivity: NSUserActivity) {
        fatalError("Not implemented.")
    }
    
    // MARK: - Private
    
    /// Same protocol as `AccessibilityTestsAppCoordinator`: `.nextPreview` → `.nextPreviewReady(name)` or `.noMorePreviews`.
    private func setUpSignalling() {
        let client: UITestsSignalling.Client
        do {
            client = try UITestsSignalling.Client(mode: .app)
        } catch {
            fatalError("Unable to start client signalling: \(error)")
        }
        
        client.signals
            .sink { [weak self] signal in
                guard let self, case .accessibilityAudit(.nextPreview) = signal else { return }
                Task { await self.showNextPreview(client: client) }
            }
            .store(in: &cancellables)
    }
    
    private func showNextPreview(client: UITestsSignalling.Client) async {
        await previewsWrapper.updateCurrentIndex()
        do {
            if previewsWrapper.isDone {
                try client.send(.accessibilityAudit(.noMorePreviews))
            } else {
                try client.send(.accessibilityAudit(.nextPreviewReady(name: previewsWrapper.previewName)))
            }
        } catch {
            fatalError("Failed sending the accessibility signal: \(error)")
        }
    }
}
