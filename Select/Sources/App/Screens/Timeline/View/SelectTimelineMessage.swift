//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A message in the Select timeline (Figma 1:560, 1:689): the sender's avatar and name in groups, the Select bubble with the time
/// and the reactions. Long press opens the message menu, a reaction toggles it.
struct SelectTimelineMessage<Content: View>: View {
    private static var avatarSide: CGFloat {
        32
    }
    
    @EnvironmentObject private var context: TimelineViewModel.Context
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var menu: SelectOpenMessageMenu?
    /// The message is in the menu, not in the chat.
    @State private var isLifted = false
    @State private var isPressed = false
    /// Runs once the menu is gone and the message is back in the chat.
    @State private var menuAction: (() -> Void)?
    @State private var bubbleSize = CGSize.zero
    @State private var isOpeningDirectChat = false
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
            
            VStack(alignment: item.isOutgoing ? .trailing : .leading, spacing: Spacing.s4) {
                VStack(alignment: .leading, spacing: Spacing.s4) {
                    if showsSenderName {
                        SelectMessageSender(name: senderName, role: senderRole)
                    }
                    message
                }
                
                // The other messages have them in the bubble.
                if style == .emoji, !reactions.isEmpty {
                    emojiReactions
                }
                
                if isNotSent {
                    SelectNotSentButton {
                        context.send(viewAction: .itemSendInfoTapped(itemID: item.id))
                    }
                }
                
                if showsReaders {
                    SelectMessageReaders(readers: readers, members: context.viewState.members, mediaProvider: context.mediaProvider)
                }
            }
            .frame(maxWidth: .infinity, alignment: item.isOutgoing ? .trailing : .leading)
        }
        .padding(.horizontal, Spacing.s16)
        .modifier(SelectSwipeToReply(isEnabled: canReply) {
            context.send(viewAction: .handleTimelineItemMenuAction(itemID: item.id, action: .reply(isThread: false)))
        })
        // The messages of a run are together.
        .padding(.top, groupStyle.shouldShowSenderDetails ? Spacing.s12 : Spacing.s2)
        .background {
            if isFocussed {
                // As much over the message as under it, into the space before the next one.
                Color.select.accentSubtle
                    .padding(.top, groupStyle.shouldShowSenderDetails ? Spacing.s10 : 0)
                    .padding(.bottom, -Spacing.s2)
            }
        }
        .onAppear(perform: loadSenderRole)
    }
    
    private var message: some View {
        // Never `actionMenuInfo`: the upstream sheet would bring back the actions Select removes.
        let upstream = upstreamMenu
        let canReact = upstream?.reactions.isEmpty == false
        let items = SelectMessageMenu.items(from: upstream, for: item, isDM: isDM)
        let hasActions = canReact || !items.isEmpty
        return messageBody(hasActions: hasActions)
            .onGeometryChange(for: CGSize.self) { $0.size } action: { bubbleSize = $0 }
            // The button under the finger must not work when the finger goes up.
            .disabled(menu != nil)
            // Under the menu it changes at once, to be ready when the message comes back.
            .transaction { transaction in
                if isLifted {
                    transaction.animation = nil
                }
            }
            .opacity(isLifted ? 0 : 1)
            .scaleEffect(isPressed ? SelectMessageMenu.pressedScale : 1)
            .gesture(SelectLongPressGesture(isEnabled: hasActions) { isPressing in
                withAnimation(isPressing ? SelectMotion.press : SelectMotion.close) { isPressed = isPressing }
            } action: { origin in
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                menu = .init(frame: CGRect(origin: origin, size: bubbleSize))
            })
            .selectOverlayWindow(item: menu) { menu in
                SelectMessageMenuView(frame: menu.frame,
                                      isOutgoing: item.isOutgoing,
                                      reactions: canReact ? SelectMessageMenu.quickReactions : [],
                                      selectedReactions: Set(reactions.filter(\.isSelected).map(\.key)),
                                      items: items) { reaction in
                    toggleReaction(reaction)
                } onOtherReaction: {
                    menuAction = { context.send(viewAction: .handleTimelineItemMenuAction(itemID: item.id, action: .react)) }
                } onItem: { menuItem in
                    menuAction = { perform(menuItem) }
                } onOpen: {
                    isLifted = true
                } onClose: {
                    isLifted = false
                    self.menu = nil
                    menuAction?()
                    menuAction = nil
                } message: {
                    messageBody(hasActions: false)
                        .frame(maxWidth: maxBubbleWidth, alignment: item.isOutgoing ? .trailing : .leading)
                }
                .environmentObject(context)
                .environment(\.timelineContext, context)
            }
            // The limit, not the width: a short message has a narrow bubble.
            .frame(maxWidth: maxBubbleWidth, alignment: item.isOutgoing ? .trailing : .leading)
    }
    
    @ViewBuilder
    private func messageBody(hasActions: Bool) -> some View {
        if style == .emoji {
            SelectEmojiMessage(text: item.body, time: item.timestamp.formattedTime(), status: status, isOutgoing: item.isOutgoing)
                .accessibilityElement(children: .combine)
                .accessibilityLabel { label in
                    Text(accessibilityAuthor)
                    label
                }
                .modifier(SelectMessageMenuAction(isEnabled: hasActions) { menu = .init(frame: nil) })
        } else {
            bubble(hasActions: hasActions)
        }
    }
    
    @ViewBuilder
    private func bubble(hasActions: Bool) -> some View {
        let action = SelectMessageMenuAction(isEnabled: hasActions) { menu = .init(frame: nil) }
        if isReadAsOne {
            bubble {
                content
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel { label in
                        Text(accessibilityAuthor)
                        label
                        Text(SelectMessageBubble<Content>.timeText(item.timestamp.formattedTime(), isEdited: item.properties.isEdited))
                        if let status = status?.accessibilityLabel {
                            Text(status)
                        }
                    }
                    .modifier(action)
            }
        } else {
            // What's inside is reached one by one: the media, the file, the player and its speed.
            bubble { content }
                .accessibilityElement(children: .contain)
                .accessibilityLabel(accessibilityAuthor)
                .modifier(action)
        }
    }
    
    private func bubble(@ViewBuilder content: () -> some View) -> some View {
        SelectMessageBubble(direction: item.isOutgoing ? .outgoing : .incoming,
                            time: item.timestamp.formattedTime(),
                            isEdited: item.properties.isEdited,
                            status: status,
                            isMedia: style == .media || style == .captionedMedia,
                            timePlacement: timePlacement,
                            isTimeAccessibilityHidden: isReadAsOne,
                            reactions: reactions,
                            onReaction: toggleReaction) {
            SelectBubbleColumn(spacing: Spacing.s6) {
                if let replyDetails = item.properties.replyDetails {
                    quote(replyDetails)
                        .padding([.top, .horizontal], style == .media || style == .captionedMedia ? Spacing.s8 : 0)
                        // Closer to the edges than the text.
                        .padding(.horizontal, style == .media || style == .captionedMedia ? 0 : -Spacing.s4)
                }
                content()
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
    
    // MARK: Menu
    
    private func perform(_ menuItem: SelectMessageMenu.Item) {
        switch menuItem {
        case .writePrivately: writePrivately()
        case .upstream(let action): perform(action)
        }
    }
    
    /// Text alone is one element with its time and status; a quote above it stays a button of its own.
    private var isReadAsOne: Bool {
        style == .bubble || style == .unsupported
    }
    
    private var accessibilityAuthor: String {
        item.isOutgoing ? L10n.commonYou : senderName
    }
    
    private var timePlacement: SelectMessageTimePlacement {
        switch style {
        case .voice, .unsupported: .beside
        case .media: .onMedia
        case .bubble, .captionedMedia: .inline
        case .file, .emoji: .below
        }
    }
    
    /// The accessibility sizes need the whole row.
    private var maxBubbleWidth: CGFloat {
        guard !dynamicTypeSize.isAccessibilitySize else { return .infinity }
        return SelectBubbleLayout.maxWidth(isDM: isDM, isOutgoing: item.isOutgoing, textLength: style == .bubble ? item.body.count : 0)
    }
    
    private func quote(_ replyDetails: TimelineItemReplyDetails) -> some View {
        SelectReplyQuote(preview: SelectReplyPreview(replyDetails, in: context.viewState), isOutgoing: item.isOutgoing) {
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
    
    private var canReply: Bool {
        item.canBeRepliedTo && context.viewState.canCurrentUserSendMessage && context.viewState.timelineKind != .pinned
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
        return SelectReadReceiptsCache.receipts(in: context).readers(of: item)
    }
    
    private var showsReaders: Bool {
        !isDM && status == .read && SelectReadReceiptsCache.receipts(in: context).isLastOwnMessage(item)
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
                                  width: Self.avatarSide, height: Self.avatarSide)
                    // 44 pt to the touch without taking room from the bubble.
                    .contentShape(Rectangle().inset(by: -Spacing.s6))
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
            context.send(viewAction: .handleTimelineItemMenuAction(itemID: item.id, action: action))
            if case .forward = action {
                // Upstream starts selecting messages to forward; Select forwards the one, without that mode.
                context.send(viewAction: .forwardMessageSelection)
                context.send(viewAction: .clearMessageSelection)
            }
            return
        }
        let viewState = context.viewState
        runtime.reportTarget = SelectReportTarget(targetUserID: item.sender.id,
                                                  // A message may come without its sender's profile; the chat's members have it.
                                                  name: item.sender.displayName ?? viewState.members[item.sender.id]?.displayName,
                                                  roomID: viewState.roomID,
                                                  eventID: item.id.eventID,
                                                  messages: item.id.eventID.map { SelectReportModel.messages(reporting: $0, in: viewState.timelineState.itemViewStates) } ?? [])
    }
    
    private func writePrivately() {
        guard !isOpeningDirectChat, let runtime, let directChats = runtime.sessionContext?.directChats else { return }
        let userID = item.sender.id
        isOpeningDirectChat = true
        Task {
            defer { isOpeningDirectChat = false }
            if let roomID = await directChats.findOrCreateRoom(with: userID) {
                runtime.openRoute?(.room(roomID: roomID, via: []))
            }
        }
    }
    
    // MARK: Reactions
    
    private var reactions: [SelectBubbleReaction] {
        item.properties.reactions.map { SelectBubbleReaction(key: $0.key, count: $0.count, isSelected: $0.isHighlighted) }
    }
    
    private func toggleReaction(_ key: String) {
        context.send(viewAction: .toggleReaction(key: key, itemID: item.id))
    }
    
    private var emojiReactions: some View {
        SelectFlowLayout(spacing: Spacing.s4, alignment: item.isOutgoing ? .trailing : .leading) {
            ForEach(reactions) { reaction in
                SelectReactionPill(emoji: reaction.key, count: reaction.count, isSelected: reaction.isSelected, placement: .timeline) {
                    toggleReaction(reaction.key)
                }
                .transition(.scale(scale: 0.3).combined(with: .opacity))
            }
        }
    }
}

private struct SelectOpenMessageMenu {
    /// Where the bubble is on the screen, unknown to VoiceOver's action.
    let frame: CGRect?
}

enum SelectTimelineMessageStyle {
    case bubble
    /// A file, or a list of them, with the time under it.
    case file
    /// Photos and videos fill the bubble, the time is on them.
    case media
    /// The same with a text below, and the time after it.
    case captionedMedia
    /// A message of emoji alone, without a bubble.
    case emoji
    /// The time is beside the player.
    case voice
    /// The time is beside the notice that stands for the message.
    case unsupported
}

/// Under a message that failed to send (Figma 1:6316): what went wrong, sending again or removing it are behind the tap.
struct SelectNotSentButton: View {
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.s6) {
                SelectIconView(.warningCircle, size: 16, relativeTo: .footnote)
                Text(SL10n.screenSelectTimelineNotSent)
                    .font(.select.captionEmphasis)
                    .multilineTextAlignment(.leading)
            }
            .foregroundStyle(.select.danger)
            .padding(.trailing, Spacing.s4)
            .contentShape(Rectangle().inset(by: -Spacing.s12))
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
    @State private var isShowingAll = false
    
    var body: some View {
        Button { isShowingAll = true } label: {
            HStack(spacing: Spacing.s8) {
                Text(SL10n.screenSelectTimelineReadBy(readers.count))
                    .font(.select.caption)
                    .foregroundStyle(.select.textSecondary)
                // As close as the letter of someone without a photo allows.
                HStack(spacing: -Spacing.s6) {
                    ForEach(readers.prefix(Self.maxPhotoCount)) { reader in
                        SelectRemoteImage(url: members[reader.userID]?.avatarURL,
                                          name: members[reader.userID]?.displayName ?? reader.userID,
                                          mediaProvider: mediaProvider, width: 24, height: 24)
                            .overlay {
                                Circle()
                                    .strokeBorder(.select.bgTimeline, lineWidth: 1)
                            }
                    }
                }
            }
            // 44 pt to the touch without moving the messages apart.
            .contentShape(Rectangle().inset(by: -Spacing.s10))
        }
        .buttonStyle(.plain)
        .selectSheet(isPresented: $isShowingAll, height: SelectReadersSheet.height(for: readers), background: .select.bgGrouped) {
            SelectReadersSheet(readers: readers, members: members, mediaProvider: mediaProvider)
        }
    }
}

/// VoiceOver's way to the message menu.
private struct SelectMessageMenuAction: ViewModifier {
    let isEnabled: Bool
    let action: () -> Void
    
    func body(content: Content) -> some View {
        content
            .accessibilityActions {
                if isEnabled {
                    Button(SL10n.a11ySelectMessageMenu, action: action)
                }
            }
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
