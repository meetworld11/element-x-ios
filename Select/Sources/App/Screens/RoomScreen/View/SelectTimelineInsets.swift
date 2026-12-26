//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

extension View {
    /// Lets the upstream timeline scroll under the header and the composer, its first and last messages resting between them.
    /// The composer marks its place with `selectTimelineBottomEdge`.
    func selectTimelineUnderBars(_ insets: SelectTimelineInsets) -> some View {
        // Under the keyboard too: the table keeps its size, only its inset follows the composer.
        ignoresSafeArea(edges: .vertical)
            // Outside `ignoresSafeArea`: as large as the space between the bars.
            .background { SelectTimelineEdge(view: insets.space).accessibilityHidden(true) }
    }
    
    /// The view the timeline ends at: the newest message rests above it.
    func selectTimelineBottomEdge(_ insets: SelectTimelineInsets) -> some View {
        overlay(alignment: .top) {
            SelectTimelineEdge(view: insets.bottomEdge)
                .frame(height: 1)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

private struct SelectTimelineEdge: UIViewRepresentable {
    let view: SelectTimelineEdgeView
    
    func makeUIView(context: Context) -> SelectTimelineEdgeView {
        view
    }
    
    func updateUIView(_ uiView: SelectTimelineEdgeView, context: Context) { }
}

/// Tells when it's laid out.
final class SelectTimelineEdgeView: UIView {
    fileprivate var onLayout: (() -> Void)?
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
    }
    
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not available.")
    }
    
    override func didMoveToWindow() {
        super.didMoveToWindow()
        onLayout?()
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        onLayout?()
    }
}

/// Insets the upstream table of messages by the parts of it that are under the bars.
///
/// While the composer moves, with the keyboard or as it grows, the messages move with it, frame by frame.
final class SelectTimelineInsets: NSObject {
    fileprivate let space = SelectTimelineEdgeView()
    fileprivate let bottomEdge = SelectTimelineEdgeView()
    
    private weak var tableView: UITableView?
    private weak var controller: UIViewController?
    private var boundsObservation: NSKeyValueObservation?
    private var displayLink: CADisplayLink?
    /// When to stop following: the composer has been still for a while.
    private var followingEnd: CFTimeInterval = 0
    
    override init() {
        super.init()
        space.onLayout = { [weak self] in self?.follow() }
        bottomEdge.onLayout = { [weak self] in self?.follow() }
        NotificationCenter.default.addObserver(self, selector: #selector(follow), name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
    }
    
    // MARK: - Private
    
    @objc private func follow() {
        guard space.window != nil, bottomEdge.window != nil else {
            stopFollowing()
            return
        }
        followingEnd = CACurrentMediaTime() + 1
        updateInsets()
        
        guard displayLink == nil else { return }
        // Retains its target until the end of the movement.
        let displayLink = CADisplayLink(target: self, selector: #selector(followFrame))
        displayLink.add(to: .main, forMode: .common)
        self.displayLink = displayLink
    }
    
    @objc private func followFrame() {
        updateInsets()
        if CACurrentMediaTime() > followingEnd {
            stopFollowing()
        }
    }
    
    private func stopFollowing() {
        displayLink?.invalidate()
        displayLink = nil
    }
    
    private func updateInsets() {
        if tableView?.window == nil {
            attach()
        }
        guard let tableView, let controller, let container = controller.view, container.bounds.height > 0, space.bounds.height > 0,
              let top = Self.position(of: space, in: container), let bottom = Self.position(of: bottomEdge, in: container) else { return }
        
        // The table is flipped: its top is the bottom of the screen.
        let insets = UIEdgeInsets(top: max(0, container.bounds.height - bottom), left: 0, bottom: max(0, top), right: 0)
        let shift = insets.top - tableView.contentInset.top
        if insets != tableView.contentInset {
            let offset = tableView.contentOffset.y
            tableView.contentInset = insets
            tableView.verticalScrollIndicatorInsets = insets
            // The messages keep their place over the composer.
            let oldest = max(-insets.top, tableView.contentSize.height + insets.bottom - tableView.bounds.height)
            tableView.contentOffset.y = min(max(offset - shift, -insets.top), oldest)
        } else if isUnderComposer {
            tableView.contentOffset.y = -insets.top
        }
    }
    
    /// Where the view is now, in the middle of an animation too.
    private static func position(of view: UIView, in container: UIView) -> CGFloat? {
        guard view.window != nil, view.window == container.window else { return nil }
        let layer = view.layer.presentation() ?? view.layer
        let containerLayer = container.layer.presentation() ?? container.layer
        return layer.convert(CGPoint.zero, to: containerLayer).y
    }
    
    /// Upstream puts the newest message at −1, which with the inset is under the composer.
    private var isUnderComposer: Bool {
        guard let tableView, tableView.contentInset.top > 1 else { return false }
        return tableView.contentOffset.y == -1 && !tableView.isTracking && !tableView.isDecelerating
    }
    
    private func attach() {
        var ancestor = space.superview
        var found: UITableView?
        while let view = ancestor, found == nil {
            found = Self.timelineTable(in: view)
            ancestor = view.superview
        }
        guard let found, let controller = found.superview?.next as? UIViewController else { return }
        
        // The rows under the bars would add the safe area to their heights, and negative additional insets don't take it away.
        if let container = controller.view, type(of: container) == UIView.self {
            object_setClass(container, SelectNoSafeAreaView.self)
        }
        tableView = found
        self.controller = controller
        found.contentInsetAdjustmentBehavior = .never
        found.automaticallyAdjustsScrollIndicatorInsets = false
        if #available(iOS 26.0, *) {
            // The bars have a fade of their own, and the system's is drawn for a table that isn't flipped.
            found.topEdgeEffect.isHidden = true
            found.bottomEdgeEffect.isHidden = true
        }
        boundsObservation = found.observe(\.bounds) { [weak self] _, _ in
            MainActor.assumeIsolated {
                // Never moves the table right here: UIKit is still changing its bounds and would call this again without an end.
                guard let self, self.isUnderComposer else { return }
                DispatchQueue.main.async { self.follow() }
            }
        }
    }
    
    private static func timelineTable(in view: UIView) -> UITableView? {
        if let table = view as? UITableView, table.superview?.next is TimelineTableViewController {
            return table
        }
        return view.subviews.lazy.compactMap { timelineTable(in: $0) }.first
    }
}

/// Replaces the class of a view that exists already, so it must not store anything.
private final class SelectNoSafeAreaView: UIView {
    override var safeAreaInsets: UIEdgeInsets {
        .zero
    }
}
