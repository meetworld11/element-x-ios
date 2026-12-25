//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A group in the catalogue (Figma «Каталог групп», 1:932): cover, title, description, type with the member count
/// and below them, on the right, the button for the user's status.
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
        VStack(alignment: .trailing, spacing: Spacing.s12) {
            Button(action: onOpen) {
                layout {
                    SelectRemoteImage(url: coverURL, name: title, mediaProvider: mediaProvider, width: 88, height: 104, cornerRadius: Radius.card)
                    
                    VStack(alignment: .leading, spacing: Spacing.s8) {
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
                        Text(details)
                            .font(.select.caption)
                            .foregroundStyle(.select.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .multilineTextAlignment(.leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            
            statusButton
        }
        .padding(Spacing.s12)
        .selectCard()
    }
    
    @ViewBuilder
    private var statusButton: some View {
        if status == .rejected {
            // Not a button: asking again is for the group's screen, which says when that is possible.
            SelectButtonBody(label: Text(buttonTitle).foregroundStyle(.select.danger), kind: .secondary, size: .compact, isPressed: false, isLoading: false)
                .allowsHitTesting(false)
        } else {
            Button(buttonTitle, action: action)
                .buttonStyle(.select(isProminent ? .primary : .secondary, size: .compact))
        }
    }
    
    private var isProminent: Bool {
        switch status {
        case .join, .open, .request: true
        case .requested, .rejected: false
        }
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
        VStack(spacing: Spacing.s12) {
            ForEach(SelectGroupCard.Status.allCases, id: \.self) { status in
                SelectGroupCard(title: "Москва — книжный клуб",
                                description: "Обсуждаем книги и встречаемся раз в месяц",
                                details: status == .join || status == .open ? "Открытая · 402 участника" : "По запросу · 88 участников",
                                status: status)
            }
        }
        .padding(Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
