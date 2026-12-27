//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

extension View {
    /// Shows the content over the whole screen in a window of its own, the keyboard under it stays open.
    /// The content gets none of the environment of the view.
    func selectOverlayWindow<Item>(item: Item?, @ViewBuilder content: (Item) -> some View) -> some View {
        background {
            if let item {
                SelectOverlayWindow(content: content(item))
                    .accessibilityHidden(true)
            }
        }
    }
}

private struct SelectOverlayWindow<Content: View>: UIViewRepresentable {
    let content: Content
    
    func makeCoordinator() -> Coordinator {
        Coordinator()
    }
    
    func makeUIView(context: Context) -> SelectOverlayAnchor {
        let view = SelectOverlayAnchor()
        view.isUserInteractionEnabled = false
        // On the screen only after the first update.
        view.onMoveToWindow = { [coordinator = context.coordinator] in coordinator.open(over: $0) }
        return view
    }
    
    func updateUIView(_ view: SelectOverlayAnchor, context: Context) {
        context.coordinator.update(content)
    }
    
    static func dismantleUIView(_ view: SelectOverlayAnchor, coordinator: Coordinator) {
        coordinator.close()
    }
    
    final class Coordinator {
        private var window: UIWindow?
        private var hostingController: SelectOverlayHostingController<Content>?
        private var content: Content?
        
        func update(_ content: Content) {
            self.content = content
            hostingController?.rootView = content
        }
        
        func close() {
            window?.isHidden = true
            window = nil
            hostingController = nil
        }
        
        /// Never the key window: the keyboard would close.
        func open(over parent: UIWindow) {
            guard window == nil, let content, let scene = parent.windowScene else { return }
            SelectKeyboardDismisser.cancelTap(in: parent)
            let hostingController = SelectOverlayHostingController(rootView: content)
            hostingController.isStatusBarHidden = scene.statusBarManager?.isStatusBarHidden ?? false
            hostingController.view.backgroundColor = .clear
            hostingController.safeAreaRegions = .container
            // The keyboard is over all windows of the app, the content stays above it.
            hostingController.additionalSafeAreaInsets.bottom = max(SelectKeyboardDismisser.keyboardHeight(in: parent) - parent.safeAreaInsets.bottom, 0)
            
            let window = UIWindow(windowScene: scene)
            window.rootViewController = hostingController
            window.backgroundColor = .clear
            window.tintColor = parent.tintColor
            window.overrideUserInterfaceStyle = parent.overrideUserInterfaceStyle
            window.accessibilityViewIsModal = true
            // On the usual level, over the ones shown before: the app lock and a call still cover it.
            window.isHidden = false
            
            self.hostingController = hostingController
            self.window = window
        }
    }
}

private final class SelectOverlayHostingController<Content: View>: UIHostingController<Content> {
    /// As on the screen under it.
    var isStatusBarHidden = false
    
    override var prefersStatusBarHidden: Bool {
        isStatusBarHidden
    }
}

private final class SelectOverlayAnchor: UIView {
    var onMoveToWindow: ((UIWindow) -> Void)?
    
    override func didMoveToWindow() {
        super.didMoveToWindow()
        if let window {
            onMoveToWindow?(window)
        }
    }
}
