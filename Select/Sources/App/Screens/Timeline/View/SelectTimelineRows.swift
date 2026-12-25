//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A run of joins, renames and other events (Figma 1:5875): every one on its row, a long run folded.
struct SelectTimelineEvents: View {
    @EnvironmentObject private var context: TimelineViewModel.Context
    @State private var isExpanded = false
    let id: TimelineItemIdentifier
    let texts: [String]
    
    init(_ item: StateRoomTimelineItem) {
        id = item.id
        texts = [SelectModerationReason.localizedCodes(in: item.body)]
    }
    
    init(_ group: CollapsibleTimelineItem) {
        id = group.id
        texts = group.items.compactMap { ($0 as? StateRoomTimelineItem).map { SelectModerationReason.localizedCodes(in: $0.body) } }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            switch presentation {
            case .hidden:
                EmptyView()
            case .rows:
                rows
            case .folded:
                toggle
                if isExpanded {
                    rows
                }
            }
        }
    }
    
    private var presentation: SelectSystemEvents.Presentation {
        SelectSystemEvents.presentation(count: texts.count,
                                        isDM: context.viewState.isDM,
                                        isAtStart: SelectSystemEvents.isAtStart(id, in: context.viewState.timelineState.itemViewStates))
    }
    
    private var rows: some View {
        ForEach(Array(texts.enumerated()), id: \.offset) { _, text in
            SelectTimelineSystemRow(text: text)
        }
    }
    
    private var toggle: some View {
        Button {
            withElementAnimation { isExpanded.toggle() }
        } label: {
            HStack(spacing: Spacing.s4) {
                Text(isExpanded ? SL10n.screenSelectTimelineHideEvents : SL10n.screenSelectTimelineShowEvents(texts.count))
                    .font(.select.captionEmphasis)
                SelectIconView(.caretDown, size: 16, relativeTo: .footnote)
                    .rotationEffect(.degrees(isExpanded ? 180 : 0))
            }
            .foregroundStyle(.select.textSecondary)
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, Spacing.s16)
    }
}

/// A line of the timeline that isn't a message (Figma 1:5875): joins, leaves, renames, calls, undecryptable messages.
struct SelectTimelineSystemRow: View {
    let text: String
    var icon: SelectIcon?
    var iconColor = Color.select.textSecondary
    var topPadding = Spacing.s12
    
    var body: some View {
        HStack(spacing: Spacing.s6) {
            if let icon {
                SelectIconView(icon, size: 16, relativeTo: .footnote)
                    .foregroundStyle(iconColor)
            }
            Text(text)
        }
        .font(.select.caption)
        .foregroundStyle(.select.textSecondary)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Spacing.s16)
        .padding(.top, topPadding)
    }
}

/// A message that can't be read: one whose key is still on its way has a clock, the others a red mark.
struct SelectTimelineUndecryptableRow: View {
    @EnvironmentObject private var context: TimelineViewModel.Context
    let item: EncryptedRoomTimelineItem
    
    var body: some View {
        let reason = SelectUndecryptableReason(item.encryptionType)
        SelectTimelineSystemRow(text: reason.text,
                                icon: reason == .waitingForKey ? .clock : .warningCircle,
                                iconColor: reason == .waitingForKey ? .select.textSecondary : .select.danger,
                                // Set apart from the events before it.
                                topPadding: SelectSystemEvents.isAfterEvents(item.id, in: context.viewState.timelineState.itemViewStates) ? Spacing.s32 : Spacing.s12)
    }
}

/// An item of the timeline; the last one keeps its distance from the composer.
struct SelectTimelineItem<Content: View>: View {
    @EnvironmentObject private var context: TimelineViewModel.Context
    let id: TimelineItemIdentifier
    @ViewBuilder let content: Content
    
    var body: some View {
        content
            .padding(.bottom, context.viewState.timelineState.uniqueIDs.last == id.uniqueID ? Spacing.s16 : 0)
    }
}

/// The day the following messages were sent («Сегодня», Figma 1:560).
struct SelectTimelineDateChip: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let text: String
    
    var body: some View {
        Text(text)
            .font(.select.caption)
            .foregroundStyle(.select.textSecondary)
            .multilineTextAlignment(dynamicTypeSize.isAccessibilitySize ? .center : .leading)
            .padding(.horizontal, Spacing.s12)
            .padding(.vertical, Spacing.s6)
            .background(Color.select.bgCard.opacity(0.8), in: Capsule(style: .circular))
            .frame(maxWidth: .infinity)
            .padding(.horizontal, Spacing.s16)
            .padding(.top, Spacing.s16)
    }
}

/// «Новые сообщения» between the read and the unread ones (Figma 1:6405).
struct SelectTimelineReadMarker: View {
    var body: some View {
        HStack(spacing: Spacing.s12) {
            line
            Text(SL10n.screenSelectTimelineNewMessages)
                .font(.select.captionEmphasis)
                .foregroundStyle(.select.accent)
                .multilineTextAlignment(.center)
                .layoutPriority(1)
            line
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.top, Spacing.s14)
        .padding(.bottom, Spacing.s4)
    }
    
    private var line: some View {
        Color.select.borderDivider
            .frame(minWidth: 16, maxWidth: .infinity)
            .frame(height: 1)
    }
}
