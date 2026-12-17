//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A message in the Select timeline (Figma 1:560, 1:689): the sender's avatar and name in groups, the Select bubble with the time,
/// the reactions and «Написать лично» under it. Long press opens the message menu, a reaction toggles it.
struct SelectTimelineMessage<Content: View>: View {
    @Environment(\.timelineContext) private var context
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let item: EventBasedTimelineItemProtocol
    let groupStyle: TimelineGroupStyle
    let runtime: SelectRuntime?
    /// Photos and videos: they come closer to the edges of the bubble.
    var isMedia = false
    @ViewBuilder let content: Content
    
    var body: some View {
        HStack(alignment: .bottom, spacing: Spacing.s8) {
            if showsAvatar {
                avatar
            }
            
            VStack(alignment: item.isOutgoing ? .trailing : .leading, spacing: Spacing.s8) {
                VStack(alignment: .leading, spacing: Spacing.s4) {
                    if showsSenderName {
                        SelectMessageSender(name: senderName, role: senderRole)
                    }
                    bubble
                }
                
                if !item.properties.reactions.isEmpty {
                    reactions
                        .padding(item.isOutgoing ? .trailing : .leading, Spacing.s4)
                }
                
                if isNotSent {
                    SelectNotSentButton {
                        context?.send(viewAction: .itemSendInfoTapped(itemID: item.id))
                    }
                }
                
                if SelectWritePrivately.isOffered(for: item, isDM: isDM, groupStyle: groupStyle) {
                    SelectWritePrivatelyButton(action: writePrivately)
                        .padding(.leading, Spacing.s4)
                }
            }
            .frame(maxWidth: .infinity, alignment: item.isOutgoing ? .trailing : .leading)
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.top, isDM ? Spacing.s10 : Spacing.s12)
        .onAppear(perform: loadSenderRole)
    }
    
    private var bubble: some View {
        SelectMessageBubble(direction: item.isOutgoing ? .outgoing : .incoming,
                            time: item.timestamp.formattedTime(),
                            isEdited: item.properties.isEdited,
                            status: status,
                            isMedia: isMedia) {
            VStack(alignment: .leading, spacing: Spacing.s8) {
                if let replyDetails = item.properties.replyDetails {
                    quote(replyDetails)
                }
                content
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: Radius.bubble, style: .continuous))
        .contextMenu { menu }
        // The limit, not the width: a short message has a narrow bubble.
        .frame(maxWidth: maxBubbleWidth, alignment: item.isOutgoing ? .trailing : .leading)
    }
    
    /// The widest bubbles of the frames, 402 pt wide; the accessibility sizes need the whole row.
    private var maxBubbleWidth: CGFloat {
        if dynamicTypeSize.isAccessibilitySize {
            .infinity
        } else if isDM {
            289
        } else {
            item.isOutgoing ? 311 : 271
        }
    }
    
    @ViewBuilder
    private var menu: some View {
        // Never `actionMenuInfo`: the upstream sheet would bring back the actions Select removes.
        let upstream = upstreamMenu
        if let reactions = upstream?.reactions.prefix(SelectMessageMenu.quickReactionCount), !reactions.isEmpty {
            ControlGroup {
                ForEach(reactions, id: \.key) { reaction in
                    Button(reaction.key) {
                        context?.send(viewAction: .toggleReaction(key: reaction.key, itemID: item.id))
                    }
                }
            }
            .controlGroupStyle(.compactMenu)
        }
        ForEach(SelectMessageMenu.items(from: upstream, for: item, isDM: isDM)) { menuItem in
            switch menuItem {
            case .writePrivately:
                Button(action: writePrivately) {
                    Label(SL10n.actionWritePrivately, systemImage: "text.bubble")
                }
            case .upstream(let action):
                Button(role: action.isDestructive ? .destructive : nil) {
                    perform(action)
                } label: {
                    if let title = SelectMessageMenu.title(of: action) {
                        Label(title.text, systemImage: title.systemImage)
                    } else {
                        action.label
                    }
                }
            }
        }
    }
    
    private func quote(_ replyDetails: TimelineItemReplyDetails) -> some View {
        SelectReplyQuote(preview: context.flatMap { SelectReplyPreview(replyDetails, in: $0.viewState) }) {
            guard context?.viewState.timelineKind != .pinned else { return }
            context?.send(viewAction: .focusOnEventID(replyDetails.eventID))
        }
    }
    
    /// The upstream menu, narrowed by `SelectMessageMenu` when shown.
    private var upstreamMenu: TimelineItemMenuActions? {
        guard let viewState = context?.viewState else { return nil }
        return TimelineItemMenuActionProvider(timelineItem: item,
                                              canCurrentUserSendMessage: viewState.canCurrentUserSendMessage,
                                              canCurrentUserRedactSelf: viewState.canCurrentUserRedactSelf,
                                              canCurrentUserRedactOthers: viewState.canCurrentUserRedactOthers,
                                              canCurrentUserPin: viewState.canCurrentUserPin,
                                              pinnedEventIDs: viewState.pinnedEventIDs,
                                              isViewSourceEnabled: viewState.isViewSourceEnabled,
                                              areThreadsEnabled: viewState.areThreadsEnabled,
                                              timelineKind: viewState.timelineKind,
                                              emojiProvider: viewState.emojiProvider).makeActions()
    }
    
    private var isDM: Bool {
        context?.viewState.isDM ?? false
    }
    
    private var showsSenderName: Bool {
        !item.isOutgoing && !isDM && groupStyle.shouldShowSenderDetails
    }
    
    /// Groups show the avatar of incoming messages, on the last one of a run.
    private var showsAvatar: Bool {
        !item.isOutgoing && !isDM
    }
    
    private var isNotSent: Bool {
        item.isOutgoing && item.properties.deliveryStatus?.isSendingFailed == true
    }
    
    private var status: SelectMessageStatus? {
        guard item.isOutgoing else { return nil }
        if isNotSent {
            return .failed
        }
        if item.properties.deliveryStatus == .sending {
            return .sending
        }
        return item.properties.orderedReadReceipts.isEmpty ? nil : .read
    }
    
    /// The sender's role in the group, or a Manager by the platform role.
    private var senderRole: SelectRoleBadge.Role? {
        guard let roomID = context?.viewState.roomID else { return nil }
        return SelectWritePrivately.role(powerLevel: runtime?.roomPowerLevels[roomID]?[item.sender.id],
                                         platformRole: runtime?.senderRoles.roles[item.sender.id])
    }
    
    /// The platform role comes from the backend; direct chats show no roles.
    private func loadSenderRole() {
        guard !item.isOutgoing, !isDM, let runtime, let apiClient = runtime.sessionContext?.apiClient else { return }
        // Not a `.task`: scrolling the message away would cancel the request of the whole batch.
        Task { await runtime.senderRoles.load(item.sender.id, using: apiClient) }
    }
    
    private var senderName: String {
        item.sender.displayName ?? item.sender.id
    }
    
    @ViewBuilder
    private var avatar: some View {
        if groupStyle == .last || groupStyle == .single {
            Button {
                context?.send(viewAction: .tappedOnSenderDetails(sender: item.sender))
            } label: {
                LoadableAvatarImage(url: item.sender.avatarURL,
                                    name: item.sender.displayName,
                                    contentID: item.sender.id,
                                    avatarSize: .user(on: .timeline),
                                    mediaProvider: context?.mediaProvider)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(SL10n.a11ySelectOpenProfile(senderName))
        } else {
            Color.clear
                .frame(width: Avatars.Size.user(on: .timeline).value, height: 1)
        }
    }
    
    /// A complaint goes to the Select moderators with the messages around it, not to the homeserver.
    private func perform(_ action: TimelineItemMenuAction) {
        guard action == .report, let runtime, let viewState = context?.viewState else {
            if case .forward = action {
                // A sheet presented while the context menu is still closing is dropped by UIKit.
                Task {
                    try? await Task.sleep(for: .milliseconds(500))
                    context?.send(viewAction: .handleTimelineItemMenuAction(itemID: item.id, action: action))
                }
            } else {
                context?.send(viewAction: .handleTimelineItemMenuAction(itemID: item.id, action: action))
            }
            return
        }
        runtime.reportTarget = SelectReportTarget(targetUserID: item.sender.id,
                                                  roomID: viewState.roomID,
                                                  eventID: item.id.eventID,
                                                  messages: item.id.eventID.map { SelectReportModel.messages(reporting: $0, in: viewState.timelineState.itemViewStates) } ?? [])
    }
    
    private func writePrivately() {
        guard let runtime, let directChats = runtime.sessionContext?.directChats else { return }
        let userID = item.sender.id
        Task {
            if let roomID = await directChats.roomID(with: userID) {
                runtime.openRoute?(.room(roomID: roomID, via: []))
            }
        }
    }
    
    private var reactions: some View {
        SelectFlowLayout(spacing: Spacing.s8, alignment: item.isOutgoing ? .trailing : .leading) {
            ForEach(item.properties.reactions, id: \.key) { reaction in
                SelectReactionPill(emoji: reaction.key, count: reaction.count, isSelected: reaction.isHighlighted) {
                    context?.send(viewAction: .toggleReaction(key: reaction.key, itemID: item.id))
                }
            }
        }
    }
}

/// Under a message that failed to send: what went wrong, sending again or removing it are behind the tap.
struct SelectNotSentButton: View {
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.s4) {
                SelectIconView(.warningCircle, size: 16, relativeTo: .footnote)
                Text(SL10n.screenSelectTimelineNotSent)
                    .font(.select.captionEmphasis)
            }
            .foregroundStyle(.select.danger)
            .frame(minHeight: 32)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(SelectA11yIdentifiers.messageNotSent)
    }
}

/// A line of the timeline that isn't a message (Figma 1:5875): joins, leaves, renames, undecryptable messages.
struct SelectTimelineSystemRow: View {
    let text: String
    var icon: SelectIcon?
    var iconColor = Color.select.textSecondary
    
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
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Spacing.s16)
        .padding(.top, Spacing.s12)
    }
}

/// The day the following messages were sent («Сегодня», Figma 1:560).
struct SelectTimelineDateChip: View {
    let text: String
    
    var body: some View {
        Text(text)
            .font(.select.caption)
            .foregroundStyle(.select.textSecondary)
            .padding(.horizontal, Spacing.s12)
            .padding(.vertical, Spacing.s6)
            .background(Color.select.bgCard.opacity(0.8), in: Capsule(style: .circular))
            .frame(maxWidth: .infinity)
            .padding(.horizontal, Spacing.s16)
            .padding(.top, Spacing.s16)
    }
}

/// The fallback bubble's content for message types Select doesn't draw (AC-C3).
struct SelectTimelineFallbackContent: View {
    var body: some View {
        Label {
            Text(SL10n.screenSelectTimelineUnsupported)
        } icon: {
            SelectIconView(.question, size: 16, relativeTo: .subheadline)
        }
        .font(.select.bodySecondary.italic())
        .foregroundStyle(.select.textSecondary)
    }
}
