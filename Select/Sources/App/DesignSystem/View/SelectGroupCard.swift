//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A group in the catalogue (Figma `Group card`, 2015:85): cover, title, description, type with the member count
/// and the button for the user's status.
struct SelectGroupCard: View {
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
    var cover: Image?
    let status: Status
    var action: () -> Void = { }
    
    var body: some View {
        HStack(alignment: .top, spacing: Spacing.s16) {
            SelectAvatar(name: title, image: cover, size: .settings)
            
            VStack(alignment: .leading, spacing: Spacing.s4) {
                Text(title)
                    .font(.select.bodyEmphasis)
                    .foregroundStyle(.select.textPrimary)
                Text(description)
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textSecondary)
                Text(details)
                    .font(.select.caption)
                    .foregroundStyle(status == .rejected ? .select.danger : .select.textSecondary)
                
                Button(buttonTitle, action: action)
                    .buttonStyle(.select(isProminent ? .primary : .secondary))
                    .disabled(status == .rejected)
                    .padding(.top, Spacing.s4)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(Spacing.s16)
        .background(.select.bgCard, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .strokeBorder(.select.borderDivider, lineWidth: 1)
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
