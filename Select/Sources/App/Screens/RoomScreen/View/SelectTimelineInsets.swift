//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

extension View {
    /// Lets the upstream timeline scroll under the header and the composer, its first and last messages resting between them.
    func selectTimelineUnderBars() -> some View {
        ignoresSafeArea(.container, edges: .vertical)
            // Outside `ignoresSafeArea`: as large as the space between the bars.
            .background { SelectTimelineInsets().accessibilityHidden(true) }
    }
}

/// Insets the upstream table of messages by the parts of it that are under the bars.
private struct SelectTimelineInsets: UIViewRepresentable {
    func makeUIView(context: Context) -> SelectTimelineInsetsView {
        SelectTimelineInsetsView()
    }
    
    func updateUIView(_ uiView: SelectTimelineInsetsView, context: Context) {
        uiView.setNeedsLayout()
    }
}

private final class SelectTimelineInsetsView: UIView {
    private weak var tableView: UITableView?
    private var lastTableSize = CGSize.zero
    private var observation: NSKeyValueObservation?
    
    init() {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
    }
    
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not available.")
    }
    
    override func didMoveToWindow() {
        super.didMoveToWindow()
        setNeedsLayout()
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        updateInsets()
        // The table can be added or resized later in the same layout pass.
        DispatchQueue.main.async { [weak self] in self?.updateInsets() }
    }
    
    private func updateInsets() {
        guard window != nil else { return }
        if tableView?.window == nil {
            attach()
        }
        guard let tableView, let container = tableView.superview, bounds.height > 0, container.bounds.height > 0 else { return }
        
        let visible = convert(bounds, to: container)
        // The table is flipped: its top is the bottom of the screen.
        let insets = UIEdgeInsets(top: max(0, container.bounds.maxY - visible.maxY), left: 0, bottom: max(0, visible.minY), right: 0)
        guard insets != tableView.contentInset else {
            if isUnderComposer {
                scrollToNewest()
            }
            return
        }
        
        let wasAtNewest = tableView.contentOffset.y <= -tableView.contentInset.top
        tableView.contentInset = insets
        tableView.verticalScrollIndicatorInsets = insets
        if wasAtNewest, !tableView.isTracking {
            scrollToNewest()
        }
    }
    
    private func attach() {
        var ancestor = superview
        var found: UITableView?
        while let view = ancestor, found == nil {
            found = Self.timelineTable(in: view)
            ancestor = view.superview
        }
        guard let found else { return }
        
        tableView = found
        found.contentInsetAdjustmentBehavior = .never
        found.automaticallyAdjustsScrollIndicatorInsets = false
        if #available(iOS 26.0, *) {
            // The bars have a fade of their own, and the system's is drawn for a table that isn't flipped.
            found.topEdgeEffect.isHidden = true
            found.bottomEdgeEffect.isHidden = true
        }
        observation = found.observe(\.bounds) { [weak self] _, _ in
            MainActor.assumeIsolated { self?.tableDidMove() }
        }
    }
    
    /// Never moves the table right here: UIKit is still changing its bounds and would call this again without an end.
    private func tableDidMove() {
        guard let tableView else { return }
        if tableView.bounds.size != lastTableSize {
            lastTableSize = tableView.bounds.size
            setNeedsLayout()
        } else if isUnderComposer {
            DispatchQueue.main.async { [weak self] in self?.updateInsets() }
        }
    }
    
    /// Upstream puts the newest message at −1, which with the inset is under the composer.
    private var isUnderComposer: Bool {
        guard let tableView, tableView.contentInset.top > 1 else { return false }
        return tableView.contentOffset.y == -1 && !tableView.isTracking && !tableView.isDecelerating
    }
    
    private func scrollToNewest() {
        guard let tableView else { return }
        tableView.contentOffset.y = -tableView.contentInset.top
    }
    
    private static func timelineTable(in view: UIView) -> UITableView? {
        if let table = view as? UITableView, table.superview?.next is TimelineTableViewController {
            return table
        }
        return view.subviews.lazy.compactMap { timelineTable(in: $0) }.first
    }
}
