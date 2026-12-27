//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Who has read the message and when: opens from «Прочитали: 4».
struct SelectReadersSheet: View {
    let readers: [ReadReceipt]
    let members: [String: RoomMemberState]
    let mediaProvider: MediaProviderProtocol?
    
    var body: some View {
        SelectBottomSheet(title: SL10n.screenSelectTimelineReadBy(readers.count), isForm: true) {
            if Self.isLong(readers) {
                ScrollView { rows }
            } else {
                rows
            }
        }
    }
    
    /// A long list scrolls in a sheet of a set height and makes its rows as they come into view.
    static func height(for readers: [ReadReceipt]) -> SelectSheetHeight {
        isLong(readers) ? .fraction(0.7) : .content
    }
    
    private static func isLong(_ readers: [ReadReceipt]) -> Bool {
        readers.count > 20
    }
    
    private var rows: some View {
        SelectCardRows(data: readers, id: \.userID, isLazy: Self.isLong(readers), dividerInset: 68, row: row)
    }
    
    private func row(_ reader: ReadReceipt) -> some View {
        let name = members[reader.userID]?.displayName ?? reader.userID
        return HStack(spacing: Spacing.s12) {
            SelectRemoteImage(url: members[reader.userID]?.avatarURL, name: name, mediaProvider: mediaProvider, width: 40, height: 40)
                .accessibilityHidden(true)
            Text(name)
                .font(.select.body)
                .foregroundStyle(.select.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            // Unknown for those who answered: their message says they've read it, not when.
            if let time = reader.formattedTimestamp {
                Text(time)
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textSecondary)
            }
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s8)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Previews

struct SelectReadersSheet_Previews: PreviewProvider, TestablePreview {
    static let names = ["@olga:select.test": "Ольга Соколова", "@igor:select.test": "Игорь Лебедев", "@irina:select.test": "Ирина Белова"]
    
    static var previews: some View {
        SelectReadersSheet(readers: [.init(userID: "@igor:select.test", formattedTimestamp: "12:45"),
                                     .init(userID: "@irina:select.test", formattedTimestamp: "12:46"),
                                     .init(userID: "@olga:select.test", formattedTimestamp: nil)],
                           members: names.mapValues { .init(displayName: $0, avatarURL: nil, status: .init()) },
                           mediaProvider: nil)
            .previewLayout(.sizeThatFits)
    }
}
