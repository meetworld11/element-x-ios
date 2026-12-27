//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A long press that tells when the finger is down and where the view is in the window.
struct SelectLongPressGesture: UIGestureRecognizerRepresentable {
    let isEnabled: Bool
    let onPressing: (Bool) -> Void
    /// The origin of the view.
    let action: (CGPoint) -> Void
    
    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
        Coordinator()
    }
    
    func makeUIGestureRecognizer(context: Context) -> SelectPressRecognizer {
        let recognizer = SelectPressRecognizer()
        // Shorter than the one of the links.
        recognizer.minimumPressDuration = 0.28
        recognizer.delegate = context.coordinator
        return recognizer
    }
    
    func updateUIGestureRecognizer(_ recognizer: SelectPressRecognizer, context: Context) {
        recognizer.isEnabled = isEnabled
        recognizer.onPressing = onPressing
    }
    
    func handleUIGestureRecognizerAction(_ recognizer: SelectPressRecognizer, context: Context) {
        guard recognizer.state == .began else { return }
        let location = recognizer.location(in: nil)
        let local = context.converter.localLocation
        action(CGPoint(x: location.x - local.x, y: location.y - local.y))
    }
    
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        /// The buttons in the message (a reaction, a photo, the player) would keep the press to themselves.
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            !(other is UIPanGestureRecognizer)
        }
    }
}

final class SelectPressRecognizer: UILongPressGestureRecognizer {
    var onPressing: ((Bool) -> Void)?
    private var isPressing = false
    
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesBegan(touches, with: event)
        setPressing(true)
    }
    
    /// Also when the finger goes on to scroll.
    override func reset() {
        super.reset()
        setPressing(false)
    }
    
    private func setPressing(_ isPressing: Bool) {
        guard self.isPressing != isPressing else { return }
        self.isPressing = isPressing
        onPressing?(isPressing)
    }
}

/// A swipe to the right answers the message: it follows the finger, and an arrow shows behind it.
struct SelectSwipeToReply: ViewModifier {
    /// Where letting go answers.
    private static let threshold: CGFloat = 56
    
    let isEnabled: Bool
    let action: () -> Void
    @State private var offset: CGFloat = 0
    
    func body(content: Content) -> some View {
        content
            .offset(x: offset)
            .background(alignment: .leading) {
                if offset > 0 {
                    arrow
                }
            }
            .gesture(SelectSwipeGesture(isEnabled: isEnabled, onChange: drag, onEnd: end))
    }
    
    private var arrow: some View {
        let progress = min(offset / Self.threshold, 1)
        return SelectIconView(.arrowBendUpLeft, size: 18)
            .foregroundStyle(.select.accent)
            .frame(width: 34, height: 34)
            .background(.select.bubbleIncoming, in: Circle())
            .scaleEffect(progress)
            .opacity(progress)
            .offset(x: Spacing.s12)
            .accessibilityHidden(true)
    }
    
    private func drag(_ translation: CGFloat) {
        // Past the threshold it pulls back.
        let newOffset = translation <= Self.threshold ? max(translation, 0) : Self.threshold + (translation - Self.threshold) * 0.25
        if offset < Self.threshold, newOffset >= Self.threshold {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
        offset = newOffset
    }
    
    private func end(isCancelled: Bool) {
        if !isCancelled, offset >= Self.threshold {
            action()
        }
        withAnimation(SelectMotion.close) { offset = 0 }
    }
}

private struct SelectSwipeGesture: UIGestureRecognizerRepresentable {
    let isEnabled: Bool
    let onChange: (CGFloat) -> Void
    let onEnd: (_ isCancelled: Bool) -> Void
    
    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
        Coordinator()
    }
    
    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let recognizer = UIPanGestureRecognizer()
        recognizer.maximumNumberOfTouches = 1
        recognizer.delegate = context.coordinator
        return recognizer
    }
    
    func updateUIGestureRecognizer(_ recognizer: UIPanGestureRecognizer, context: Context) {
        recognizer.isEnabled = isEnabled
    }
    
    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        switch recognizer.state {
        case .began, .changed: onChange(recognizer.translation(in: nil).x)
        case .ended: onEnd(false)
        case .cancelled, .failed: onEnd(true)
        default: break
        }
    }
    
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        /// The swipe back starts here.
        private static let edgeWidth: CGFloat = 24
        
        /// Only to the right: up and down scrolls the chat.
        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer else { return false }
            let velocity = pan.velocity(in: nil)
            let start = pan.location(in: nil).x - pan.translation(in: nil).x
            return start > Self.edgeWidth && velocity.x > 0 && velocity.x > abs(velocity.y) * 1.5
        }
        
        /// Since iOS 26 the swipe back works all over the screen, here only from the edge or where there is no message.
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
            other is UIPanGestureRecognizer && !(other.view is UIScrollView)
        }
    }
}
