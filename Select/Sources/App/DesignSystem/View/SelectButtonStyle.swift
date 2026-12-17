//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

extension ButtonStyle where Self == SelectButtonStyle {
    /// The Select button (Figma `Button`, 2011:42); `fillsWidth` stretches it across the screen, as the main actions of screens.
    static func select(_ kind: SelectButtonStyle.Kind = .primary,
                       size: SelectButtonStyle.Size = .regular,
                       isLoading: Bool = false,
                       fillsWidth: Bool = false) -> SelectButtonStyle {
        SelectButtonStyle(kind: kind, size: size, isLoading: isLoading, fillsWidth: fillsWidth)
    }
}

/// The Select button (Figma `Button`, 2011:42): 52 pt high, pressed at 80 % and disabled at 40 % opacity.
struct SelectButtonStyle: ButtonStyle {
    enum Kind: CaseIterable {
        /// The main action of a screen.
        case primary
        /// A secondary action.
        case secondary
        /// An irreversible action: blocking, removing a member.
        case danger
        /// An action without a background.
        case text
    }
    
    enum Size: CaseIterable {
        /// 52 pt: the buttons of a screen or a sheet.
        case regular
        /// 44 pt: the actions inside a card (Figma «Каталог групп», «Управление группой»).
        case compact
        /// A 36 pt capsule: joining the call above the timeline (Figma «Группа: идёт звонок»).
        case capsule
    }
    
    let kind: Kind
    var size = Size.regular
    var isLoading = false
    var fillsWidth = false
    
    func makeBody(configuration: Configuration) -> some View {
        SelectButtonBody(label: configuration.label, kind: kind, size: size, isPressed: configuration.isPressed, isLoading: isLoading, fillsWidth: fillsWidth)
    }
}

/// The look of a `SelectButtonStyle` button in one state, so previews can show the pressed state too.
struct SelectButtonBody<Label: View>: View {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let label: Label
    let kind: SelectButtonStyle.Kind
    var size = SelectButtonStyle.Size.regular
    let isPressed: Bool
    let isLoading: Bool
    var fillsWidth = false
    
    var body: some View {
        HStack(spacing: Spacing.s8) {
            if isLoading {
                ProgressView()
                    .controlSize(.small)
                    .tint(foreground)
            }
            
            label
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                .minimumScaleFactor(dynamicTypeSize.isAccessibilitySize ? 1 : 0.8)
                .multilineTextAlignment(dynamicTypeSize.isAccessibilitySize ? .center : .leading)
        }
        .font(size == .regular ? .select.button : .select.bodySecondaryEmphasis)
        .foregroundStyle(foreground)
        .padding(.horizontal, horizontalPadding)
        .padding(.vertical, dynamicTypeSize.isAccessibilitySize ? Spacing.s8 : 0)
        .frame(maxWidth: fillsWidth ? .infinity : nil, minHeight: minHeight)
        .background(background, in: shape)
        .contentShape(shape)
        .opacity(opacity)
        .allowsHitTesting(!isLoading)
    }
    
    private var shape: AnyShape {
        size == .capsule ? AnyShape(Capsule(style: .circular)) : AnyShape(RoundedRectangle(cornerRadius: Radius.button, style: .continuous))
    }
    
    private var minHeight: CGFloat {
        switch size {
        case .regular: 52
        case .compact: 44
        case .capsule: 36
        }
    }
    
    private var horizontalPadding: CGFloat {
        switch size {
        case _ where fillsWidth: Spacing.s12
        case .regular: Spacing.s24
        case .compact: Spacing.s20
        case .capsule: Spacing.s16
        }
    }
    
    private var opacity: Double {
        if !isEnabled {
            0.4
        } else if isPressed {
            0.8
        } else {
            1
        }
    }
    
    private var foreground: Color {
        switch kind {
        case .primary, .danger: .select.textOnAccent
        case .secondary: .select.textPrimary
        case .text: .select.accent
        }
    }
    
    private var background: Color {
        switch kind {
        case .primary: .select.accent
        case .secondary: .select.bgSecondary
        case .danger: .select.danger
        case .text: .clear
        }
    }
}

/// Buttons side by side, one under another at the accessibility text sizes.
struct SelectButtonRow<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ViewBuilder let content: Content
    
    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: Spacing.s8)) : AnyLayout(HStackLayout(spacing: Spacing.s8))
        layout { content }
    }
}

// MARK: - Previews

struct SelectButtonStyle_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(alignment: .leading, spacing: Spacing.s16) {
            ForEach(SelectButtonStyle.Kind.allCases, id: \.self) { kind in
                Grid(alignment: .leading, horizontalSpacing: Spacing.s8, verticalSpacing: Spacing.s8) {
                    GridRow {
                        SelectButtonBody(label: Text("Написать"), kind: kind, isPressed: false, isLoading: false)
                        SelectButtonBody(label: Text("Написать"), kind: kind, isPressed: true, isLoading: false)
                    }
                    GridRow {
                        SelectButtonBody(label: Text("Написать"), kind: kind, isPressed: false, isLoading: false)
                            .disabled(true)
                        SelectButtonBody(label: Text("Написать"), kind: kind, isPressed: false, isLoading: true)
                    }
                }
            }
        }
        .padding(Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
        .previewDisplayName("States")
        
        VStack(spacing: Spacing.s16) {
            Button { } label: {
                Text("Написать").frame(maxWidth: .infinity)
            }
            .buttonStyle(.select())
            
            Button("Заблокировать") { }
                .buttonStyle(.select(.danger))
            
            Button("Отмена") { }
                .buttonStyle(.select(.text))
        }
        .padding(Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
        .previewDisplayName("Buttons")
        
        VStack(alignment: .leading, spacing: Spacing.s16) {
            ForEach(SelectButtonStyle.Size.allCases, id: \.self) { size in
                HStack(spacing: Spacing.s8) {
                    Button("Отклонить") { }
                        .buttonStyle(.select(.secondary, size: size))
                    Button("Принять") { }
                        .buttonStyle(.select(size: size))
                }
            }
        }
        .padding(Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
        .previewDisplayName("Sizes")
    }
}
