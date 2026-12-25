//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// An icon on a tinted circle or rounded square twice its size; both grow with the text.
struct SelectIconBackdrop: View {
    @ScaledMetric private var size: CGFloat
    
    private let icon: SelectIcon
    private let iconSize: CGFloat
    private let color: Color
    private let fill: Color
    private let cornerRadius: CGFloat?
    
    /// Creates a circle, or a rounded square with a `cornerRadius`.
    init(_ icon: SelectIcon, size: CGFloat, color: Color = .select.accent, fill: Color = .select.accentSubtle, cornerRadius: CGFloat? = nil) {
        self.icon = icon
        iconSize = size / 2
        self.color = color
        self.fill = fill
        self.cornerRadius = cornerRadius
        // At the steps of the body style the backdrop would take the width of the screen.
        _size = ScaledMetric(wrappedValue: size, relativeTo: .largeTitle)
    }
    
    var body: some View {
        SelectIconView(icon, size: iconSize, relativeTo: .largeTitle)
            .foregroundStyle(color)
            .frame(width: size, height: size)
            .background(fill, in: shape)
    }
    
    private var shape: AnyShape {
        if let cornerRadius {
            AnyShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        } else {
            AnyShape(Circle())
        }
    }
}

/// A full-screen status: an icon in a circle, a title and a message, optional details, buttons at the bottom
/// and the terms of service link (Figma «Аккаунт заблокирован» 1:2240, «Сеанс завершён» 2041:2).
struct SelectStatusLayout<Details: View, Buttons: View>: View {
    enum Tone {
        case accent
        case danger
    }
    
    @State private var isAboveHomeIndicator = true
    
    let icon: SelectIcon
    var tone = Tone.accent
    let title: String
    let message: String
    var termsURL: URL?
    /// 32 pt in Figma «Уведомления» 1:2461.
    var topPadding: CGFloat = Spacing.s24
    /// 8 pt in Figma «Уведомления» 1:2461.
    var buttonSpacing: CGFloat = Spacing.s12
    @ViewBuilder var details: Details
    @ViewBuilder var buttons: Buttons
    
    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 0) {
                    SelectIconBackdrop(icon, size: 88, color: toneColor, fill: toneFill)
                        .padding(.bottom, Spacing.s20)
                    
                    Text(title)
                        .font(.select.titleScreen)
                        .foregroundStyle(.select.textPrimary)
                        .multilineTextAlignment(.center)
                        .accessibilityAddTraits(.isHeader)
                        .padding(.bottom, Spacing.s12)
                    Text(message)
                        .font(.select.body)
                        .lineSpacing(Spacing.s2)
                        .foregroundStyle(.select.textSecondary)
                        .multilineTextAlignment(.center)
                    
                    details
                        .padding(.top, Spacing.s32)
                    
                    // Pinned, the buttons would take half the screen at accessibility sizes.
                    SelectTextSizeGate(.accessibility) {
                        buttonStack
                            .padding(.top, Spacing.s32)
                    }
                }
                // Without buttons nothing else stretches the screen.
                .frame(maxWidth: .infinity)
                .padding(.horizontal, Spacing.s20)
                .padding(.top, topPadding)
                .padding(.bottom, Spacing.s16)
                .modifier(SelectStatusCentering())
            }
            .scrollBounceBehavior(.basedOnSize)
            
            SelectTextSizeGate(.regular) {
                buttonStack
                    .padding(.horizontal, Spacing.s20)
                    .padding(.bottom, isAboveHomeIndicator ? 0 : Spacing.s16)
            }
        }
        .selectReadHomeIndicator($isAboveHomeIndicator)
        .background(Color.select.bgScreen)
    }
    
    private var buttonStack: some View {
        VStack(spacing: buttonSpacing) {
            buttons
            if let termsURL {
                Link(destination: termsURL) {
                    Text(SL10n.actionSelectTerms)
                        .font(.select.bodyMedium)
                        .foregroundStyle(.select.accent)
                        .frame(minHeight: 44)
                }
                .padding(.top, Spacing.s8)
            }
        }
    }
    
    private var toneColor: Color {
        switch tone {
        case .accent: .select.accent
        case .danger: .select.danger
        }
    }
    
    private var toneFill: Color {
        switch tone {
        case .accent: .select.accentSubtle
        case .danger: .select.danger.opacity(0.1)
        }
    }
}

/// A little above the middle of the free height; at the accessibility sizes, where it scrolls, from the top.
private struct SelectStatusCentering: ViewModifier {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    func body(content: Content) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            content
        } else {
            content
                .containerRelativeFrame(.vertical, alignment: .center) { height, _ in height * 0.9 }
        }
    }
}

// MARK: - Previews

struct SelectStatusLayout_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        SelectStatusLayout(icon: .lockSimple, tone: .danger, title: "Сеанс завершён",
                           message: "Войдите снова по номеру телефона.",
                           termsURL: "https://select.test/terms") {
            EmptyView()
        } buttons: {
            Button("Войти снова") { }
                .buttonStyle(.select(size: .medium, fillsWidth: true))
        }
        .previewDisplayName("Danger")
        
        SelectStatusLayout(icon: .bell, title: "Включите уведомления",
                           message: "Сообщения из ваших групп и личных чатов приходят сразу, даже когда приложение закрыто.",
                           topPadding: Spacing.s32,
                           buttonSpacing: Spacing.s8) {
            VStack(spacing: 0) {
                SelectListRow(title: "Новые сообщения", icon: .chatCircleText)
                SelectListRow(title: "Запросы на вступление", icon: .userPlus)
            }
            .selectCard()
        } buttons: {
            Button("Продолжить") { }
                .buttonStyle(.select(size: .medium, fillsWidth: true))
            Button("Не сейчас") { }
                .buttonStyle(.select(.text, size: .medium, fillsWidth: true))
        }
        .previewDisplayName("Accent")
    }
}

struct SelectIconBackdrop_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            SelectIconBackdrop(.bell, size: 112)
            SelectIconBackdrop(.magnifyingGlass, size: 80, color: .select.textSecondary, fill: .select.bgSecondary)
            SelectIconBackdrop(.warningCircle, size: 56, color: .select.danger, fill: .select.danger.opacity(0.1))
            SelectIconBackdrop(.key, size: 48, cornerRadius: Radius.buttonCompact)
        }
        .padding(Spacing.s16)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
