//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A group in the catalogue: the cover, the title, the description, the type with the member count
/// and on the right of it the button or the state of the user's request, with a divider below.
struct SelectGroupCard: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    enum Status: CaseIterable {
        /// An open group the user can join.
        case join
        /// A group the user is in.
        case open
        /// A closed group the user can ask to join.
        case request
        /// The join request is waiting for an admin.
        case requested
        /// The join request was rejected.
        case rejected
    }
    
    let title: String
    let description: String
    /// The group type and member count, e.g. «Открытая · 402 участника».
    let details: String
    var coverURL: URL?
    var mediaProvider: MediaProviderProtocol?
    let status: Status
    /// The button for the status.
    var action: () -> Void = { }
    /// A tap on the group itself.
    var onOpen: () -> Void = { }
    
    var body: some View {
        // At accessibility sizes the cover would leave no room for the text beside it.
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout = isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s12)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
        layout {
            SelectRemoteImage(url: coverURL, name: title, mediaProvider: mediaProvider, width: 76, height: 76, isGroup: true)
                .frame(maxHeight: .infinity, alignment: .top)
                .onTapGesture(perform: onOpen)
            
            VStack(alignment: .leading, spacing: Spacing.s4) {
                Button(action: onOpen) {
                    VStack(alignment: .leading, spacing: Spacing.s2) {
                        Text(title)
                            .font(.select.bodyEmphasis)
                            .foregroundStyle(.select.textPrimary)
                            .lineLimit(isStacked ? nil : 1)
                        if !description.isEmpty {
                            Text(description)
                                .font(.select.bodySecondary)
                                .foregroundStyle(.select.textSecondary)
                                .lineLimit(isStacked ? nil : 2)
                        }
                    }
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint(details)
                
                let footer = isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s8)) : AnyLayout(HStackLayout(spacing: Spacing.s8))
                footer {
                    Text(details)
                        .font(.select.caption)
                        .foregroundStyle(.select.textSecondary)
                        .accessibilityHidden(true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    statusButton
                        .fixedSize(horizontal: !isStacked, vertical: false)
                }
                .frame(minHeight: 44)
            }
            .padding(.bottom, Spacing.s8)
            .overlay(alignment: .bottom) { SelectDivider() }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.leading, Spacing.s16)
        .padding(.trailing, isStacked ? Spacing.s16 : 0)
        .padding(.top, Spacing.s12)
    }
    
    @ViewBuilder
    private var statusButton: some View {
        switch status {
        case .requested:
            state(icon: .clock, color: .select.textSecondary)
        case .rejected:
            // Not a button: asking again is for the group's screen, which says when that is possible.
            state(icon: .x, color: .select.danger)
        case .join, .open, .request:
            Button(buttonTitle, action: action)
                .buttonStyle(.select(.secondary, size: .capsule))
                .padding(.trailing, Spacing.s16)
        }
    }
    
    private func state(icon: SelectIcon, color: Color) -> some View {
        HStack(spacing: Spacing.s4) {
            SelectIconView(icon, size: 16, relativeTo: .footnote)
            Text(buttonTitle)
                .font(.select.captionEmphasis)
        }
        .foregroundStyle(color)
        .padding(.trailing, Spacing.s16)
        .accessibilityElement(children: .combine)
    }
    
    private var buttonTitle: String {
        switch status {
        case .join: SL10n.actionJoin
        case .open: SL10n.actionOpen
        case .request: SL10n.actionSendJoinRequest
        case .requested: SL10n.commonJoinRequestSent
        case .rejected: SL10n.commonJoinRequestRejected
        }
    }
}

// MARK: - Previews

struct SelectGroupCard_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: 0) {
            ForEach(SelectGroupCard.Status.allCases, id: \.self) { status in
                SelectGroupCard(title: "Москва — книжный клуб",
                                description: "Обсуждаем книги и встречаемся раз в месяц",
                                details: status == .join || status == .open ? "Открытая · 402 участника" : "По запросу · 88 участников",
                                status: status)
            }
        }
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
