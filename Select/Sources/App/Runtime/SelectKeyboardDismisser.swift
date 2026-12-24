//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import SwiftUI

/// Closes the keyboard on a tap outside of the text fields, on every screen of the app.
final class SelectKeyboardDismisser: NSObject {
    private var cancellable: AnyCancellable?
    
    /// Adds the tap recogniser to each window that becomes key; the app's covers and sheets share its window.
    func start() {
        guard cancellable == nil else { return }
        cancellable = NotificationCenter.default.publisher(for: UIWindow.didBecomeKeyNotification)
            .compactMap { $0.object as? UIWindow }
            .sink { [weak self] in self?.install(on: $0) }
    }
    
    func install(on window: UIWindow) {
        guard window.gestureRecognizers?.contains(where: { $0.delegate === self }) != true else { return }
        let recognizer = UITapGestureRecognizer(target: self, action: #selector(closeKeyboard))
        // The tap still reaches the button or the row under it.
        recognizer.cancelsTouchesInView = false
        recognizer.delegate = self
        window.addGestureRecognizer(recognizer)
    }
    
    /// Whether a tap on `view` at `point` of the window is outside of everything that needs the keyboard.
    func closesKeyboard(tapOn view: UIView, at point: CGPoint, in window: UIWindow) -> Bool {
        let responders = sequence(first: view as UIResponder, next: \.next)
        // The system's Copy and Paste menu isn't in a view controller: without the keyboard it would have nowhere to paste.
        guard responders.contains(where: { $0 is UIViewController }),
              !responders.contains(where: { $0 is UITextInput }) else {
            return false
        }
        return !SelectKeyboardAreaView.all.allObjects.contains { area in
            // Not one on a screen that a sheet covers.
            area.window === window && layer(of: area) === layer(of: view) && area.bounds.contains(area.convert(point, from: window))
        }
    }
    
    /// The window's own subview that contains the view: each presented screen has one.
    private func layer(of view: UIView) -> UIView? {
        sequence(first: view, next: \.superview).first { $0.superview is UIWindow }
    }
    
    @objc private func closeKeyboard(_ recognizer: UITapGestureRecognizer) {
        recognizer.view?.endEditing(true)
    }
}

extension SelectKeyboardDismisser: UIGestureRecognizerDelegate {
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        guard let window = gestureRecognizer.view as? UIWindow, let view = touch.view else { return false }
        return closesKeyboard(tapOn: view, at: touch.location(in: window), in: window)
    }
    
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        true
    }
}

extension View {
    /// Keeps the keyboard open on a tap here: a text field with its buttons, the message composer.
    func selectKeepsKeyboard() -> some View {
        background { SelectKeyboardArea().accessibilityHidden(true) }
    }
}

private struct SelectKeyboardArea: UIViewRepresentable {
    func makeUIView(context: Context) -> SelectKeyboardAreaView {
        SelectKeyboardAreaView()
    }
    
    func updateUIView(_ uiView: SelectKeyboardAreaView, context: Context) { }
}

/// Marks the place of a view on the window: SwiftUI draws its buttons without views of their own to look for.
final class SelectKeyboardAreaView: UIView {
    static let all = NSHashTable<SelectKeyboardAreaView>.weakObjects()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        Self.all.add(self)
    }
    
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
