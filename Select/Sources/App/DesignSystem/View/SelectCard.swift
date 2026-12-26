//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

extension View {
    /// The Select card around a group of rows or a form: a rounded fill without an outline that clips the content.
    ///
    /// `bg/card` stands out on `bg/grouped`; on `bg/screen` pass `bgGrouped`.
    func selectCard(fill: Color = .select.bgCard) -> some View {
        let shape = RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
        // Cuts the divider under the last row.
        return padding(.bottom, -SelectDivider.height)
            // Rounded by itself too: inside a sheet, which rounds only its top corners, the clip loses the lower ones.
            .background(fill, in: shape)
            .clipShape(shape)
    }
}

/// The line between the rows of a card.
struct SelectDivider: View {
    static let height: CGFloat = 1
    
    var body: some View {
        Rectangle()
            .fill(.select.borderDivider)
            .frame(height: Self.height)
            .accessibilityHidden(true)
    }
}

/// Rows in a card with a `SelectDivider` between them, for rows that don't draw their own (`SelectListRow` does).
struct SelectCardRows<Data: RandomAccessCollection, ID: Hashable, Row: View>: View {
    let data: Data
    let id: KeyPath<Data.Element, ID>
    /// Makes the rows as they scroll into view, for lists that may be long. The height is then an estimate, so not in a sheet sized by its content.
    var isLazy = false
    /// Up to the text of the rows.
    var dividerInset: CGFloat = Spacing.s16
    @ViewBuilder let row: (Data.Element) -> Row
    
    var body: some View {
        if !data.isEmpty {
            Group {
                if isLazy {
                    LazyVStack(spacing: 0) { rows }
                } else {
                    VStack(spacing: 0) { rows }
                }
            }
            .selectCard()
        }
    }
    
    private var rows: some View {
        ForEach(data, id: id) { element in
            // One view for each element: a lazy stack doesn't go through all the data to count them.
            VStack(spacing: 0) {
                if element[keyPath: id] != data.first?[keyPath: id] {
                    SelectDivider()
                        .padding(.leading, dividerInset)
                }
                row(element)
            }
        }
    }
}

// MARK: - Previews

struct SelectCard_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            VStack(spacing: 0) {
                SelectListRow(title: "Уведомления", icon: .bell, accessory: .chevron) { }
                SelectListRow(title: "Выйти", style: .danger) { }
            }
            .selectCard()
            
            SelectCardRows(data: ["Москва", "Дубай"], id: \.self) { city in
                Text(city)
                    .font(.select.body)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Spacing.s16)
            }
            
            Text("Нужно внимание")
                .font(.select.body)
                .padding(Spacing.s16)
                .selectCard(fill: .select.bgWarning)
        }
        .padding(Spacing.s16)
        .background(Color.select.bgGrouped)
        .previewLayout(.sizeThatFits)
    }
}
