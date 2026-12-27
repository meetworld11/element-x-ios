//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The text of a message: names in place of the pills, links in the tint of the bubble, paragraphs set apart (Figma 1:6983).
struct SelectMessageBody: View {
    @EnvironmentObject private var context: TimelineViewModel.Context
    @Environment(\.openURL) private var openURL
    let text: AttributedString
    
    var body: some View {
        let paragraphs = paragraphs
        let links = SelectMessageText.links(in: paragraphs)
        VStack(alignment: .leading, spacing: Spacing.s8) {
            ForEach(Array(paragraphs.enumerated()), id: \.offset) { index, paragraph in
                if index == paragraphs.count - 1 {
                    SelectTextWithTime(text: Text(paragraph))
                } else {
                    Text(paragraph)
                }
            }
        }
        // One element for VoiceOver, with the links as its actions.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(paragraphs.map { String($0.characters) }.joined(separator: "\n"))
        .accessibilityAddTraits(.isStaticText)
        .accessibilityActions {
            ForEach(Array(links.enumerated()), id: \.offset) { _, link in
                Button(link.title) { openURL(link.url) }
            }
        }
    }
    
    private var paragraphs: [AttributedString] {
        let named = SelectMessageText.replacingPills(in: text) { pill in
            context.viewState.buildMessagePreview(formattedBody: pill, plainBody: "")
        }
        return SelectMessageText.paragraphs(of: SelectMessageText.styled(named))
    }
}

/// A message of emoji alone: large and without a bubble (Figma 1:6983).
struct SelectEmojiMessage: View {
    let text: String
    let time: String
    let status: SelectMessageStatus?
    let isOutgoing: Bool
    
    var body: some View {
        VStack(alignment: isOutgoing ? .trailing : .leading, spacing: Spacing.s4) {
            Text(text)
                .font(.select.titleLarge)
            HStack(spacing: Spacing.s8) {
                Text(time)
                    .font(.select.time)
                statusIcon
            }
            .foregroundStyle(status == .failed ? .select.danger : .select.textSecondary)
        }
        .opacity(status == .sending ? 0.7 : 1)
    }
    
    @ViewBuilder
    private var statusIcon: some View {
        switch status {
        case .sending:
            SelectIconView(.clock, size: 16, relativeTo: .caption, accessibilityLabel: SelectMessageStatus.sending.accessibilityLabel)
        case .read:
            SelectIconView(.checksBold, size: 16, relativeTo: .caption, accessibilityLabel: SelectMessageStatus.read.accessibilityLabel)
                .foregroundStyle(.select.accent)
        case .failed:
            // «Не отправлено» under the message says it.
            SelectIconView(.warningCircleFill, size: 16, relativeTo: .caption)
        case nil:
            EmptyView()
        }
    }
}
