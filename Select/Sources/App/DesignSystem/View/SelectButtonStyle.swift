//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

extension ButtonStyle where Self == SelectButtonStyle {
    /// The Select button (Figma `Button`, 2011:42); `fillsWidth` stretches it across the screen, as the main actions of screens.
    static func select(_ kind: SelectButtonStyle.Kind = .primary, isLoading: Bool = false, fillsWidth: Bool = false) -> SelectButtonStyle {
        SelectButtonStyle(kind: kind, isLoading: isLoading, fillsWidth: fillsWidth)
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
    
    let kind: Kind
    var isLoading = false
    var fillsWidth = false
    
    func makeBody(configuration: Configuration) -> some View {
        SelectButtonBody(label: configuration.label, kind: kind, isPressed: configuration.isPressed, isLoading: isLoading, fillsWidth: fillsWidth)
    }
}

/// The look of a `SelectButtonStyle` button in one state, so previews can show the pressed state too.
struct SelectButtonBody<Label: View>: View {
    @Environment(\.isEnabled) private var isEnabled
    
    let label: Label
    let kind: SelectButtonStyle.Kind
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
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .font(.select.button)
        .foregroundStyle(foreground)
        .padding(.horizontal, fillsWidth ? Spacing.s12 : Spacing.s24)
        .frame(maxWidth: fillsWidth ? .infinity : nil, minHeight: 52)
        .background(background, in: RoundedRectangle(cornerRadius: Radius.button, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: Radius.button, style: .continuous))
        .opacity(opacity)
        .allowsHitTesting(!isLoading)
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
    }
}
