//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A choice of two or three sections or kinds (Figma «Управление группой» 1:1148, «Создание группы» 1:1116):
/// the selected segment is a `bg/card` pill on a `bg/secondary` track.
struct SelectSegmentedControl<Value: Hashable>: View {
    struct Segment {
        let value: Value
        let title: String
    }
    
    let segments: [Segment]
    @Binding var selection: Value
    
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    var body: some View {
        // The titles don't fit side by side at the accessibility sizes.
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: Spacing.s4)) : AnyLayout(HStackLayout(spacing: Spacing.s4))
        layout {
            ForEach(segments, id: \.value) { segment in
                button(segment)
            }
        }
        .padding(Spacing.s4)
        .background(.select.bgSecondary, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }
    
    private func button(_ segment: Segment) -> some View {
        let isSelected = segment.value == selection
        return Button {
            selection = segment.value
        } label: {
            Text(segment.title)
                // Three titles don't fit in the larger size.
                .font(segments.count > 2 ? .select.captionEmphasis : .select.bodySecondaryEmphasis)
                .foregroundStyle(isSelected ? .select.textPrimary : .select.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, Spacing.s4)
                .frame(maxWidth: .infinity, minHeight: 40)
                .background {
                    if isSelected {
                        RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                            .fill(.select.bgCard)
                            .selectShadow(SelectShadow.small)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Previews

struct SelectSegmentedControl_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            SelectSegmentedControl(segments: [.init(value: 0, title: "Участники"), .init(value: 1, title: "Модераторы"), .init(value: 2, title: "Настройки")],
                                   selection: .constant(0))
            SelectSegmentedControl(segments: [.init(value: 0, title: "Открытая"), .init(value: 1, title: "Закрытая")], selection: .constant(1))
                .padding(Spacing.s16)
                .selectCard()
        }
        .padding(Spacing.s16)
        .background(Color.select.bgSecondary)
        .previewLayout(.sizeThatFits)
    }
}
