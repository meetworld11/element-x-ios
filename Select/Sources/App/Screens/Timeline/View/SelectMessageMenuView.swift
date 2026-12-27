//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The message menu over the blurred chat: the quick reactions, the message where it was in the chat, and the actions under it.
struct SelectMessageMenuView<Message: View>: View {
    /// Where the message is on the screen; in the middle when it's unknown, as for VoiceOver.
    let frame: CGRect?
    let isOutgoing: Bool
    let reactions: [String]
    /// The ones the user has put already.
    let selectedReactions: Set<String>
    let items: [SelectMessageMenu.Item]
    let onReaction: (String) -> Void
    let onOtherReaction: () -> Void
    let onItem: (SelectMessageMenu.Item) -> Void
    /// The menu is on the screen, the message in it over the one in the chat.
    var onOpen: () -> Void = { }
    /// The message is back in its place.
    let onClose: () -> Void
    @ViewBuilder let message: Message
    @State private var phase = Phase.opening
    
    private enum Phase {
        case opening
        case open
        case closing
    }
    
    private var isOpen: Bool {
        phase == .open
    }
    
    var body: some View {
        ZStack {
            backdrop
                .opacity(isOpen ? 1 : 0)
            GeometryReader { geometry in
                SelectMessageMenuLayout(frame: frame?.offsetBy(dx: -geometry.frame(in: .global).minX, dy: -geometry.frame(in: .global).minY),
                                        isOutgoing: isOutgoing,
                                        isOpen: isOpen,
                                        spacing: Spacing.s8,
                                        margin: Spacing.s12) {
                    if reactions.isEmpty {
                        Color.clear.frame(width: 0, height: 0)
                    } else {
                        reactionBar
                            .scaleEffect(isOpen ? 1 : 0.4, anchor: isOutgoing ? .bottomTrailing : .bottomLeading)
                            .opacity(isOpen ? 1 : 0)
                    }
                    message
                        // Cut at the bottom, not squeezed.
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(minHeight: 0, maxHeight: .infinity, alignment: .top)
                        // Only when it's too long: on the way back it may be growing with a reaction.
                        .mask { Rectangle().scale(isOpen ? 1 : 3) }
                        .allowsHitTesting(false)
                        // As the finger left it in the chat.
                        .scaleEffect(phase == .opening && frame != nil ? SelectMessageMenu.pressedScale : 1)
                    if items.isEmpty {
                        Color.clear.frame(width: 0, height: 0)
                    } else {
                        actions
                            .scaleEffect(isOpen ? 1 : 0.4, anchor: isOutgoing ? .topTrailing : .topLeading)
                            .opacity(isOpen ? 1 : 0)
                    }
                }
            }
            .padding(.vertical, Spacing.s8)
        }
        .allowsHitTesting(isOpen)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, close)
        .onAppear {
            onOpen()
            withAnimation(SelectMotion.open) { phase = .open }
        }
    }
    
    private func close() {
        guard isOpen else { return }
        withAnimation(SelectMotion.close, completionCriteria: .logicallyComplete) {
            phase = .closing
        } completion: {
            onClose()
        }
    }
    
    private var backdrop: some View {
        ZStack {
            if ProcessInfo.isRunningUnitTests {
                Color.select.bgTimeline
            } else {
                Rectangle()
                    .fill(.ultraThinMaterial)
            }
            Color.select.overlayScrim.opacity(0.3)
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture(perform: close)
        .accessibilityHidden(true)
    }
    
    private var reactionBar: some View {
        HStack(spacing: Spacing.s2) {
            ForEach(Array(reactions.enumerated()), id: \.element) { index, reaction in
                let isSelected = selectedReactions.contains(reaction)
                Button {
                    onReaction(reaction)
                    close()
                } label: {
                    Text(reaction)
                        .font(.select.titleLarge)
                        .minimumScaleFactor(0.5)
                        .frame(width: 44, height: 44)
                        .background(isSelected ? Color.select.accentSubtle : .clear, in: Circle())
                        .contentShape(Circle())
                }
                // One after another.
                .scaleEffect(isOpen ? 1 : 0.2)
                .animation(isOpen ? SelectMotion.reaction.delay(Double(index) * 0.025) : SelectMotion.close, value: isOpen)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
            Button {
                onOtherReaction()
                close()
            } label: {
                SelectIconView(.plus, size: 20)
                    .foregroundStyle(.select.textPrimary)
                    .frame(width: 44, height: 44)
                    .background(.select.accentSubtle, in: Circle())
                    .contentShape(Circle())
            }
            .accessibilityLabel(SL10n.actionSelectReact)
        }
        .buttonStyle(.plain)
        // The row is as wide as the screen allows.
        .dynamicTypeSize(...DynamicTypeSize.large)
        .padding(Spacing.s6)
        .selectGlass(in: Capsule(style: .circular))
    }
    
    private var actions: some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(items) { item in
                    if item == firstDestructive, item != items.first {
                        SelectDivider()
                            .padding(.horizontal, Spacing.s16)
                            .padding(.vertical, Spacing.s4)
                    }
                    Button {
                        onItem(item)
                        close()
                    } label: {
                        label(of: item)
                            .labelStyle(SelectMessageMenuLabelStyle())
                            .foregroundStyle(isDestructive(item) ? .select.danger : .select.textPrimary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, Spacing.s6)
        }
        .scrollBounceBehavior(.basedOnSize)
        .modifier(SelectMessageMenuWidth())
        .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .selectGlass(in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }
    
    @ViewBuilder
    private func label(of item: SelectMessageMenu.Item) -> some View {
        switch item {
        case .writePrivately:
            Label(SL10n.actionWritePrivately, systemImage: "text.bubble")
        case .upstream(let action):
            if let title = SelectMessageMenu.title(of: action) {
                Label(title.text, systemImage: title.systemImage)
            } else {
                action.label
            }
        }
    }
    
    private var firstDestructive: SelectMessageMenu.Item? {
        items.first(where: isDestructive)
    }
    
    private func isDestructive(_ item: SelectMessageMenu.Item) -> Bool {
        if case .upstream(let action) = item {
            action.isDestructive
        } else {
            false
        }
    }
}

/// Wider with a larger text, as far as the narrowest iPhone allows.
private struct SelectMessageMenuWidth: ViewModifier {
    @ScaledMetric(relativeTo: .body) private var width: CGFloat = 260
    
    func body(content: Content) -> some View {
        content.frame(width: min(width, 340))
    }
}

private struct SelectMessageMenuLabelStyle: LabelStyle {
    @ScaledMetric(relativeTo: .body) private var iconWidth: CGFloat = 24
    
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Spacing.s12) {
            configuration.icon
                .frame(width: iconWidth)
            configuration.title
                .multilineTextAlignment(.leading)
        }
        .font(.select.body)
        .padding(.vertical, Spacing.s4)
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .padding(.horizontal, Spacing.s16)
        .contentShape(Rectangle())
    }
}

/// The reactions, the message and the actions in a column. The message stays where it was in the chat, unless the others
/// don't fit over and under it; a message that's too long for the screen is cut.
private nonisolated struct SelectMessageMenuLayout: Layout {
    let frame: CGRect?
    let isOutgoing: Bool
    /// While it isn't, the message is exactly where it is in the chat.
    let isOpen: Bool
    /// Between the parts.
    let spacing: CGFloat
    /// To the edges of the screen.
    let margin: CGFloat
    
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions()
    }
    
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 3 else { return }
        let limit = ProposedViewSize(width: bounds.width - 2 * margin, height: nil)
        let bar = subviews[0].sizeThatFits(limit)
        var message = subviews[1].sizeThatFits(limit)
        var actions = subviews[2].sizeThatFits(limit)
        let barHeight = bar.height > 0 ? bar.height + spacing : 0
        
        // A part of the message stays in sight over the longest menu.
        let minMessageHeight = min(message.height, 80)
        actions.height = min(actions.height, bounds.height - barHeight - minMessageHeight - spacing)
        let underMessage = actions.height > 0 ? actions.height + spacing : 0
        message.height = min(message.height, bounds.height - barHeight - underMessage)
        
        let height = barHeight + message.height + underMessage
        let preferred = frame.map { bounds.minY + $0.minY } ?? bounds.midY - message.height / 2
        let open = min(max(preferred, bounds.minY + barHeight), bounds.maxY - height + barHeight)
        // By the bottom: a new reaction makes the message taller, and the chat grows up from the composer.
        let y = if !isOpen, let frame {
            bounds.minY + frame.maxY - message.height
        } else {
            open
        }
        
        func x(_ width: CGFloat) -> CGFloat {
            let x = if let frame {
                isOutgoing ? bounds.minX + frame.maxX - width : bounds.minX + frame.minX
            } else {
                bounds.midX - width / 2
            }
            return min(max(x, bounds.minX + margin), bounds.maxX - margin - width)
        }
        subviews[0].place(at: CGPoint(x: x(bar.width), y: y - barHeight), proposal: .init(bar))
        subviews[1].place(at: CGPoint(x: x(message.width), y: y), proposal: .init(message))
        subviews[2].place(at: CGPoint(x: x(actions.width), y: y + message.height + spacing), proposal: .init(actions))
    }
}

// MARK: - Previews

struct SelectMessageMenuView_Previews: PreviewProvider, TestablePreview {
    static let incoming: [SelectMessageMenu.Item] = [.upstream(.reply(isThread: false)), .upstream(.copy), .upstream(.forward(itemID: .randomEvent)), .writePrivately, .upstream(.report)]
    static let outgoing: [SelectMessageMenu.Item] = [.upstream(.reply(isThread: false)), .upstream(.copy), .upstream(.forward(itemID: .randomEvent)), .upstream(.edit)]
    
    static var previews: some View {
        menu(frame: CGRect(x: 56, y: 240, width: 240, height: 60), isOutgoing: false, items: incoming) {
            SelectMessageBubble(direction: .incoming, text: "Буду в 21:00. Стол на шестерых можно?", time: "12:40")
                .frame(maxWidth: 271, alignment: .leading)
        }
        .previewDisplayName("Incoming")
        
        menu(frame: CGRect(x: 160, y: 600, width: 200, height: 40), isOutgoing: true, items: outgoing) {
            SelectMessageBubble(direction: .outgoing, text: "Да, есть три места", time: "12:44", status: .read)
        }
        .previewDisplayName("Outgoing")
    }
    
    private static func menu(frame: CGRect, isOutgoing: Bool, items: [SelectMessageMenu.Item], @ViewBuilder message: () -> some View) -> some View {
        SelectMessageMenuView(frame: frame, isOutgoing: isOutgoing, reactions: SelectMessageMenu.quickReactions, selectedReactions: ["😍"], items: items,
                              onReaction: { _ in }, onOtherReaction: { }, onItem: { _ in }, onClose: { }, message: message)
    }
}
