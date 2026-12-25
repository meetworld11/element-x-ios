//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The people to mention while typing «@…», over the composer (Figma «Группа: упоминание @» 1:6244).
struct SelectMentionSuggestions: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var rowsHeight: CGFloat = 0
    let items: [SuggestionItem]
    let mediaProvider: MediaProviderProtocol?
    /// The role in the group by user ID.
    let role: (String) -> SelectRoleBadge.Role?
    let onSelect: (SuggestionItem) -> Void
    
    /// Four rows and a part of the next one, so that the list looks scrollable; at the accessibility sizes two and a part.
    private var maxRowsHeight: CGFloat {
        dynamicTypeSize.isAccessibilitySize ? 300 : 270
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(items) { item in
                        if item.id != items.first?.id {
                            SelectDivider()
                                .padding(.leading, Spacing.s16 + 44 + Spacing.s12)
                        }
                        row(item)
                    }
                }
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { rowsHeight = $0 }
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(height: min(rowsHeight, maxRowsHeight))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // Not glass: the messages behind would show through the names.
        .background(Color.select.bgCard)
        .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .selectShadow(SelectShadow.menu)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(SL10n.screenSelectGroupManagementMembers)
    }
    
    private func row(_ item: SuggestionItem) -> some View {
        // At accessibility sizes the badge goes under the name.
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s4)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
        return Button {
            onSelect(item)
        } label: {
            HStack(spacing: Spacing.s12) {
                SelectRemoteImage(url: item.selectAvatarURL, name: item.displayName, mediaProvider: mediaProvider, width: 44, height: 44)
                layout {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(item.displayName)
                            .font(.select.body)
                            .foregroundStyle(.select.textPrimary)
                        if let nick = item.selectNick {
                            Text(highlightingMatch(in: nick, of: item))
                                .font(.select.caption)
                                .foregroundStyle(.select.textSecondary)
                        }
                    }
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if let role = role(item.id) {
                        SelectRoleBadge(role: role)
                    }
                }
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    
    private func highlightingMatch(in nick: String, of item: SuggestionItem) -> AttributedString {
        var result = AttributedString(nick)
        if let length = item.selectMatchLength {
            let match = result.startIndex..<result.index(result.startIndex, offsetByCharacters: length)
            result[match].swiftUI.font = .select.captionEmphasis
            result[match].swiftUI.foregroundColor = .select.accent
        }
        return result
    }
}
