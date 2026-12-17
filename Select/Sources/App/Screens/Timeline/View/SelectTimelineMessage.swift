//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A message in the Select timeline: the sender's avatar and name in groups, the Select bubble with the time,
/// the reactions under it. Long press opens the message menu, a reaction toggles it.
struct SelectTimelineMessage<Content: View>: View {
    @Environment(\.timelineContext) private var context
    let item: EventBasedTimelineItemProtocol
    let groupStyle: TimelineGroupStyle
    let runtime: SelectRuntime?
    @ViewBuilder let content: Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s8) {
            message
            
            if isNotSent {
                SelectNotSentButton {
                    context?.send(viewAction: .itemSendInfoTapped(itemID: item.id))
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
            
            if showsWritePrivately {
                // Under the bubble, not beside the avatar.
                SelectWritePrivatelyButton(action: writePrivately)
                    .padding(.leading, Avatars.Size.user(on: .timeline).value + Spacing.s8)
            }
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.top, groupStyle.shouldShowSenderDetails ? Spacing.s8 : Spacing.s4 / 2)
        .onAppear(perform: loadSenderRole)
    }
    
    private var message: some View {
        HStack(alignment: .bottom, spacing: Spacing.s8) {
            if item.isOutgoing {
                Spacer(minLength: Spacing.s32 * 2)
            } else if showsAvatar {
                avatar
            }
            
            VStack(alignment: item.isOutgoing ? .trailing : .leading, spacing: Spacing.s4) {
                SelectMessageBubble(direction: item.isOutgoing ? .outgoing : .incoming,
                                    sender: showsSenderName ? .init(name: senderName, role: senderRole) : nil,
                                    time: item.timestamp.formattedTime(),
                                    isEdited: item.properties.isEdited,
                                    isRead: item.isOutgoing && !item.properties.orderedReadReceipts.isEmpty) {
                    VStack(alignment: .leading, spacing: Spacing.s8) {
                        if let replyDetails = item.properties.replyDetails {
                            quote(replyDetails)
                        }
                        content
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: Radius.bubble, style: .continuous))
                .contextMenu {
                    // Never `actionMenuInfo`: the upstream sheet would bring back the actions Select removes.
                    let menu = upstreamMenu
                    if let reactions = menu?.reactions.prefix(SelectMessageMenu.quickReactionCount), !reactions.isEmpty {
                        ControlGroup {
                            ForEach(reactions, id: \.key) { reaction in
                                Button(reaction.key) {
                                    context?.send(viewAction: .toggleReaction(key: reaction.key, itemID: item.id))
                                }
                            }
                        }
                        .controlGroupStyle(.compactMenu)
                    }
                    ForEach(SelectMessageMenu.actions(from: menu, for: item, isDM: isDM)) { action in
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
                
                if !item.properties.reactions.isEmpty {
                    reactions
                }
            }
            
            if !item.isOutgoing {
                Spacer(minLength: Spacing.s32 * 2)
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
        !isDM
    }
    
    private var isNotSent: Bool {
        item.isOutgoing && item.properties.deliveryStatus?.isSendingFailed == true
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
    
    /// Under the last message of a run by a Manager, or by the group's admin or moderator (AC-C10).
    private var showsWritePrivately: Bool {
        !item.isOutgoing && !isDM && (groupStyle == .last || groupStyle == .single) && senderRole != nil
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
        SelectFlowLayout(spacing: Spacing.s4, alignment: item.isOutgoing ? .trailing : .leading) {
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

/// A line of the timeline that isn't a message: joins, leaves, renames, undecryptable messages.
struct SelectTimelineSystemRow: View {
    let text: String
    var icon: SelectIcon?
    
    var body: some View {
        HStack(spacing: Spacing.s4) {
            if let icon {
                SelectIconView(icon, size: 14, relativeTo: .footnote)
            }
            Text(text)
        }
        .font(.select.caption)
        .foregroundStyle(.select.textSecondary)
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Spacing.s32)
        .padding(.vertical, Spacing.s4)
    }
}

/// The day the following messages were sent («Сегодня»).
struct SelectTimelineDateChip: View {
    let text: String
    
    var body: some View {
        Text(text)
            .font(.select.captionEmphasis)
            .foregroundStyle(.select.textSecondary)
            .padding(.horizontal, Spacing.s12)
            .padding(.vertical, Spacing.s4)
            .background(.select.bgCard, in: Capsule(style: .circular))
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.s8)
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
