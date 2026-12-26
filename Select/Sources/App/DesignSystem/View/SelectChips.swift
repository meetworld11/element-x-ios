//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A scrolling row of filters, one of them picked: the cities of the chats and of the catalogue, the groups of requests, the roles.
struct SelectChips<Value: Hashable>: View {
    struct Chip {
        let value: Value
        let title: String
        var count: Int?
        var accessibilityIdentifier = ""
    }
    
    let chips: [Chip]
    @Binding var selection: Value
    /// `bgCard` on `bg/grouped`.
    var fill = Color.select.bgInput
    
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: Spacing.s8) {
                    ForEach(chips, id: \.value) { chip in
                        button(chip)
                            .id(chip.value)
                    }
                }
                .selectAnimation(selection)
                .padding(.horizontal, Spacing.s16)
                // The touch area is taller than the chips.
                .padding(.vertical, Spacing.s4)
            }
            .scrollIndicators(.hidden)
            .onChange(of: selection, initial: true) { oldValue, newValue in
                if oldValue == newValue {
                    proxy.scrollTo(newValue, anchor: .center)
                } else {
                    withSelectAnimation { proxy.scrollTo(newValue, anchor: .center) }
                }
            }
        }
    }
    
    private func button(_ chip: Chip) -> some View {
        let isSelected = chip.value == selection
        return Button {
            selection = chip.value
        } label: {
            HStack(spacing: Spacing.s6) {
                Text(chip.title)
                    .font(.select.bodySecondaryEmphasis)
                if let count = chip.count {
                    Text("\(count)")
                        .font(.select.caption)
                        .opacity(0.75)
                }
            }
            .lineLimit(1)
            .foregroundStyle(isSelected ? .select.textOnAccent : .select.textPrimary)
            .padding(.horizontal, Spacing.s14)
            .frame(minHeight: 36)
            .background(isSelected ? Color.select.accent : fill, in: Capsule(style: .circular))
            .contentShape(Rectangle().inset(by: -Spacing.s4))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(chip.accessibilityIdentifier)
    }
}

// MARK: - Previews

struct SelectChips_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        SelectChips(chips: [.init(value: 0, title: "Все"),
                            .init(value: 1, title: "Москва", count: 12),
                            .init(value: 2, title: "Петербург", count: 7),
                            .init(value: 3, title: "Лондон", count: 5)],
                    selection: .constant(1))
            .frame(width: 402)
            .background(Color.select.bgScreen)
            .previewLayout(.sizeThatFits)
    }
}
