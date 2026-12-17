//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A message in the Select timeline (Figma 1:560, 1:689): the sender's avatar and name in groups, the Select bubble with the time,
/// the reactions and «Написать лично» under it. Long press opens the message menu, a reaction toggles it.
struct SelectTimelineMessage<Content: View>: View {
    private static var avatarSide: CGFloat {
        32
    }
    
    @EnvironmentObject private var context: TimelineViewModel.Context
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let item: EventBasedTimelineItemProtocol
    let groupStyle: TimelineGroupStyle
    let runtime: SelectRuntime?
    var style = SelectTimelineMessageStyle.bubble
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
                    message
                }
                
                if !item.properties.reactions.isEmpty {
                    reactions
                        .padding(item.isOutgoing ? .trailing : .leading, Spacing.s4)
                }
                
                if isNotSent {
                    SelectNotSentButton {
                        context.send(viewAction: .itemSendInfoTapped(itemID: item.id))
                    }
                }
                
                if showsReaders {
                    SelectMessageReaders(readers: readers, members: context.viewState.members, mediaProvider: context.mediaProvider) {
                        context.readReceiptsSummaryInfo = .init(orderedReceipts: readers, id: item.id)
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
        .background {
            if isFocussed {
                // As much over the message as under it, into the space before the next one.
                Color.select.accentSubtle
                    .padding(.top, Spacing.s6)
                    .padding(.bottom, -Spacing.s4)
            }
        }
        .onAppear(perform: loadSenderRole)
    }
    
    private var message: some View {
        Group {
            if style == .emoji {
                SelectEmojiMessage(text: item.body, time: item.timestamp.formattedTime(), status: status, isOutgoing: item.isOutgoing)
            } else {
                bubble
            }
        }
        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: Radius.bubble, style: .continuous))
        .contextMenu { menu }
        // The limit, not the width: a short message has a narrow bubble.
        .frame(maxWidth: maxBubbleWidth, alignment: item.isOutgoing ? .trailing : .leading)
    }
    
    private var bubble: some View {
        SelectMessageBubble(direction: item.isOutgoing ? .outgoing : .incoming,
                            time: item.timestamp.formattedTime(),
                            isEdited: item.properties.isEdited,
                            status: status,
                            isMedia: style == .media,
                            timePlacement: timePlacement) {
            VStack(alignment: .leading, spacing: Spacing.s8) {
                if let replyDetails = item.properties.replyDetails {
                    quote(replyDetails)
                }
                content
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
    
    private var timePlacement: SelectMessageTimePlacement {
        switch style {
        case .voice: .over
        case .unsupported: .beside
        case .bubble, .media, .emoji: .below
        }
    }
    
    /// The accessibility sizes need the whole row.
    private var maxBubbleWidth: CGFloat {
        guard !dynamicTypeSize.isAccessibilitySize else { return .infinity }
        return SelectBubbleLayout.maxWidth(isDM: isDM, isOutgoing: item.isOutgoing, textLength: style == .bubble ? item.body.count : 0)
    }
    
    @ViewBuilder
    private var menu: some View {
        // Never `actionMenuInfo`: the upstream sheet would bring back the actions Select removes.
        let upstream = upstreamMenu
        if upstream?.reactions.isEmpty == false {
            ControlGroup {
                ForEach(SelectMessageMenu.quickReactions, id: \.self) { reaction in
                    Button(reaction) {
                        context.send(viewAction: .toggleReaction(key: reaction, itemID: item.id))
                    }
                }
            }
            .controlGroupStyle(.compactMenu)
            Button {
                afterMenu { context.send(viewAction: .handleTimelineItemMenuAction(itemID: item.id, action: .react)) }
            } label: {
                Label(SL10n.actionSelectReact, systemImage: "face.smiling")
            }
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
        SelectReplyQuote(preview: SelectReplyPreview(replyDetails, in: context.viewState)) {
            guard context.viewState.timelineKind != .pinned else { return }
            context.send(viewAction: .focusOnEventID(replyDetails.eventID))
        }
    }
    
    /// The upstream menu, narrowed by `SelectMessageMenu` when shown.
    private var upstreamMenu: TimelineItemMenuActions? {
        let viewState = context.viewState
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
        context.viewState.isDM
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
        return readers.isEmpty ? nil : .read
    }
    
    /// Nobody when the user doesn't share their own receipts, like upstream.
    private var readers: [ReadReceipt] {
        guard item.isOutgoing, context.viewState.showReadReceipts else { return [] }
        return SelectReadReceipts.readers(of: item, in: context.viewState.timelineState.itemViewStates)
    }
    
    private var showsReaders: Bool {
        !isDM && status == .read && SelectReadReceipts.isLastOwnMessage(item, in: context.viewState.timelineState.itemViewStates)
    }
    
    /// The message a quote or a link led to.
    private var isFocussed: Bool {
        guard let eventID = item.id.eventID else { return false }
        return context.viewState.timelineState.focussedEvent?.eventID == eventID
    }
    
    /// The sender's role in the group, or a Manager by the platform role.
    private var senderRole: SelectRoleBadge.Role? {
        SelectWritePrivately.role(powerLevel: runtime?.roomPowerLevels[context.viewState.roomID]?[item.sender.id],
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
                context.send(viewAction: .tappedOnSenderDetails(sender: item.sender))
            } label: {
                SelectRemoteImage(url: item.sender.avatarURL, name: senderName, mediaProvider: context.mediaProvider,
                                  width: Self.avatarSide, height: Self.avatarSide, placeholderColor: .select.bgCard)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(SL10n.a11ySelectOpenProfile(senderName))
        } else {
            Color.clear
                .frame(width: Self.avatarSide, height: 1)
        }
    }
    
    /// A complaint goes to the Select moderators with the messages around it, not to the homeserver.
    private func perform(_ action: TimelineItemMenuAction) {
        guard action == .report, let runtime else {
            if case .forward = action {
                afterMenu {
                    // Upstream starts selecting messages to forward; Select forwards the one, without that mode.
                    context.send(viewAction: .handleTimelineItemMenuAction(itemID: item.id, action: action))
                    context.send(viewAction: .forwardMessageSelection)
                    context.send(viewAction: .clearMessageSelection)
                }
            } else {
                context.send(viewAction: .handleTimelineItemMenuAction(itemID: item.id, action: action))
            }
            return
        }
        let viewState = context.viewState
        let target = SelectReportTarget(targetUserID: item.sender.id,
                                        // A message may come without its sender's profile; the chat's members have it.
                                        name: item.sender.displayName ?? viewState.members[item.sender.id]?.displayName,
                                        roomID: viewState.roomID,
                                        eventID: item.id.eventID,
                                        messages: item.id.eventID.map { SelectReportModel.messages(reporting: $0, in: viewState.timelineState.itemViewStates) } ?? [])
        afterMenu { runtime.reportTarget = target }
    }
    
    /// A sheet presented while the context menu is still closing is dropped by UIKit.
    private func afterMenu(_ action: @escaping () -> Void) {
        Task {
            try? await Task.sleep(for: .milliseconds(500))
            action()
        }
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
                    context.send(viewAction: .toggleReaction(key: reaction.key, itemID: item.id))
                }
            }
        }
    }
}

enum SelectTimelineMessageStyle {
    case bubble
    /// Photos and videos: they come closer to the edges of the bubble.
    case media
    /// A message of emoji alone, without a bubble.
    case emoji
    /// The time is in the line of its length.
    case voice
    /// The time is beside the notice that stands for the message.
    case unsupported
}

/// Under a message that failed to send (Figma 1:6316): what went wrong, sending again or removing it are behind the tap.
struct SelectNotSentButton: View {
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.s8) {
                SelectIconView(.warningCircle, size: 18, relativeTo: .subheadline)
                Text(SL10n.screenSelectTimelineNotSent)
                    .font(.select.bodySecondaryEmphasis)
                    .multilineTextAlignment(.leading)
            }
            .foregroundStyle(.select.danger)
            .padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s4)
            .frame(minHeight: 44)
            .background(.select.bubbleIncoming, in: Capsule(style: .circular))
            .overlay {
                Capsule(style: .circular)
                    .strokeBorder(.select.danger, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(SelectA11yIdentifiers.messageNotSent)
    }
}

/// «Прочитали: 4» with their photos, under the last of one's own messages in a group (Figma 1:6316).
struct SelectMessageReaders: View {
    /// As many photos as the frame shows.
    private static let maxPhotoCount = 4
    
    let readers: [ReadReceipt]
    let members: [String: RoomMemberState]
    let mediaProvider: MediaProviderProtocol?
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.s8) {
                Text(SL10n.screenSelectTimelineReadBy(readers.count))
                    .font(.select.caption)
                    .foregroundStyle(.select.textSecondary)
                // As close as the letter of someone without a photo allows.
                HStack(spacing: -Spacing.s6) {
                    ForEach(readers.prefix(Self.maxPhotoCount)) { reader in
                        SelectRemoteImage(url: members[reader.userID]?.avatarURL,
                                          name: members[reader.userID]?.displayName ?? reader.userID,
                                          mediaProvider: mediaProvider, width: 24, height: 24, placeholderColor: .select.bgCard)
                            .overlay {
                                Circle()
                                    .strokeBorder(.select.bgTimeline, lineWidth: 1)
                            }
                    }
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// The fallback bubble's content for message types Select doesn't draw (AC-C3).
struct SelectTimelineFallbackContent: View {
    let isOutgoing: Bool
    
    var body: some View {
        HStack(spacing: Spacing.s8) {
            SelectIconView(.question, size: 20)
            Text(SL10n.screenSelectTimelineUnsupported)
        }
        .font(.select.body.italic())
        .foregroundStyle(isOutgoing ? .select.bubbleOwnSecondary : .select.textSecondary)
    }
}
