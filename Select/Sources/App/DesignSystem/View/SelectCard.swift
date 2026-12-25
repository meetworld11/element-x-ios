//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

extension View {
    /// The Select card around a group of rows or a form: `bg/card` with a rounded outline that clips the content.
    ///
    /// The outline is `border/divider`; a card that needs attention has a thicker one in its own colour.
    func selectCard(border: Color = .select.borderDivider, lineWidth: CGFloat = 1) -> some View {
        modifier(SelectCardModifier(border: border, lineWidth: lineWidth))
    }
}

private struct SelectCardModifier: ViewModifier {
    let border: Color
    let lineWidth: CGFloat
    
    private var shape: RoundedRectangle {
        // Not `.continuous`: around one row its outline gets notches in the middle of the sides.
        RoundedRectangle(cornerRadius: Radius.card, style: .circular)
    }
    
    func body(content: Content) -> some View {
        content
            .background(Color.select.bgCard)
            .clipShape(shape)
            .overlay { shape.strokeBorder(border, lineWidth: lineWidth) }
    }
}

/// The line between the rows of a card.
struct SelectDivider: View {
    var body: some View {
        Rectangle()
            .fill(.select.borderDivider)
            .frame(height: 1)
            .accessibilityHidden(true)
    }
}

/// Rows in a card with a `SelectDivider` between them, for rows that don't draw their own (`SelectListRow` does).
struct SelectCardRows<Data: RandomAccessCollection, ID: Hashable, Row: View>: View {
    let data: Data
    let id: KeyPath<Data.Element, ID>
    /// Makes the rows as they scroll into view, for lists that may be long. The height is then an estimate, so not in a sheet sized by its content.
    var isLazy = false
    @ViewBuilder let row: (Data.Element) -> Row
    
    var body: some View {
        // An empty card would be a line of two borders.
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
                .selectCard(border: .select.badgeAdmin, lineWidth: 2)
        }
        .padding(Spacing.s16)
        .background(Color.select.bgSecondary)
        .previewLayout(.sizeThatFits)
    }
}
