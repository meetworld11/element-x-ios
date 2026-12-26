//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A screen opened from a tab's root (Figma «Пользователи и роли» 1:1311, «Мои запросы» 2004:208): the title
/// in the bar, cards on `bg/grouped`.
struct SelectNestedScreen<Content: View>: View {
    let title: String
    /// The gap between the blocks: 12 pt in «Пользователи и роли» and «Жалобы» (Figma 1:1311, 1:1395).
    var spacing: CGFloat = Spacing.s16
    @ViewBuilder let content: Content
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: spacing) {
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding([.horizontal, .top], Spacing.s16)
            .padding(.bottom, Spacing.s24)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.select.bgGrouped)
        .selectPlainNavigationBar()
        .selectNavigationTitle(title)
    }
}

/// The name of a group or a person over the content: 28 pt.
struct SelectScreenTitle: View {
    let title: String
    
    var body: some View {
        Text(title)
            .font(.select.titleScreen)
            .foregroundStyle(.select.textPrimary)
            .accessibilityAddTraits(.isHeader)
    }
}

extension View {
    /// The system bar with a small title: the content scrolls under its glass buttons.
    func selectPlainNavigationBar() -> some View {
        navigationBarTitleDisplayMode(.inline)
    }
    
    /// The title in the middle of the navigation bar, in the colour and size of the design: the system one is black.
    func selectNavigationTitle(_ title: String) -> some View {
        navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(title)
                        .font(.select.bodyEmphasis)
                        .foregroundStyle(.select.textPrimary)
                        .lineLimit(1)
                        // The bar doesn't grow with the text, as the system's titles.
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                        .accessibilityAddTraits(.isHeader)
                }
            }
    }
    
    /// Buttons pinned below the content, which fades out under them into `background`.
    ///
    /// Hide it with `isPresented`, not by dropping the modifier: the content would start over, scrolled to the top.
    /// With two or more buttons hide it at the accessibility text sizes, where it would take half the screen, and put them
    /// at the end of the content, as `SelectJoinRoomScreen` does.
    func selectBottomBar(isPresented: Bool = true, topPadding: CGFloat = Spacing.s12, background: Color = .select.bgGrouped, @ViewBuilder _ buttons: () -> some View) -> some View {
        modifier(SelectBottomBarModifier(isPresented: isPresented, topPadding: topPadding, background: background, buttons: buttons()))
    }
    
    /// A header pinned above the content, which fades out under it into `background`: the system's soft edge, a gradient before iOS 26 and in snapshots.
    func selectTopBar(background: Color, @ViewBuilder _ header: () -> some View) -> some View {
        modifier(SelectTopBarModifier(background: background, header: header()))
    }
    
    /// Tells whether the view ends right above the home indicator, which is enough space below the buttons (Figma «Вход» 1:2).
    ///
    /// On a phone with a home button, above the keyboard or a tab bar the buttons need a padding of their own.
    func selectReadHomeIndicator(_ isAboveHomeIndicator: Binding<Bool>) -> some View {
        onGeometryChange(for: Bool.self) { isHomeIndicatorInset($0.safeAreaInsets.bottom) } action: { isAboveHomeIndicator.wrappedValue = $0 }
    }
}

/// Whether the bottom safe area is the home indicator's: none has no indicator, a larger one has the keyboard or a tab bar.
nonisolated func isHomeIndicatorInset(_ bottomInset: CGFloat) -> Bool {
    (1...40).contains(bottomInset)
}

private struct SelectBottomBarModifier<Buttons: View>: ViewModifier {
    @State private var isAboveHomeIndicator = true
    
    let isPresented: Bool
    let topPadding: CGFloat
    let background: Color
    let buttons: Buttons
    
    func body(content: Content) -> some View {
        content
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if isPresented {
                    VStack(spacing: Spacing.s12) { buttons }
                        .padding(.horizontal, Spacing.s16)
                        .padding(.top, topPadding)
                        .padding(.bottom, isAboveHomeIndicator ? 0 : Spacing.s12)
                        .frame(maxWidth: .infinity)
                        .background {
                            LinearGradient(stops: [.init(color: background.opacity(0), location: 0), .init(color: background, location: 0.25)],
                                           startPoint: .top,
                                           endPoint: .bottom)
                                .ignoresSafeArea(edges: .bottom)
                                .allowsHitTesting(false)
                        }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .selectAnimation(isPresented)
            .selectReadHomeIndicator($isAboveHomeIndicator)
    }
}

private struct SelectTopBarModifier<Header: View>: ViewModifier {
    let background: Color
    let header: Header
    
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *), !ProcessInfo.isRunningUnitTests {
            content
                .safeAreaBar(edge: .top, spacing: 0) { bar }
                .scrollEdgeEffectStyle(.soft, for: .top)
        } else {
            content
                .safeAreaInset(edge: .top, spacing: 0) {
                    bar.background { SelectTopFade(background: background) }
                }
        }
    }
    
    private var bar: some View {
        VStack(spacing: 0) { header }
            .frame(maxWidth: .infinity)
    }
}

/// The background of a header the content scrolls under: solid behind the status bar, see-through at the lower edge.
struct SelectTopFade: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let background: Color
    
    var body: some View {
        LinearGradient(stops: [.init(color: background, location: reduceTransparency ? 1 : 0.5), .init(color: background.opacity(0), location: 1)],
                       startPoint: .top,
                       endPoint: .bottom)
            .ignoresSafeArea(edges: .top)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// A text button of a toolbar or a sheet header in the accent, e.g. «Готово», «Отмена».
struct SelectHeaderButton: View {
    @Environment(\.isEnabled) private var isEnabled
    let title: String
    /// `bodyEmphasis` in «Мои города» (Figma 1:4963), `body` in «Создание группы» (1:1079).
    var font: Font = .select.bodyMedium
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(font)
                .foregroundStyle(isEnabled ? .select.accent : .select.textSecondary)
                // Taller to the touch without moving what's around the button.
                .contentShape(Rectangle().inset(by: -Spacing.s12))
        }
    }
}

// MARK: - Previews

struct SelectNestedScreen_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        NavigationStack {
            SelectNestedScreen(title: "Настройки платформы") {
                SelectSectionHeader(title: "Города")
                VStack(spacing: 0) {
                    SelectListRow(title: "Москва", accessory: .detail("12 групп"))
                    SelectListRow(title: "Лондон", accessory: .detail("5 групп"))
                }
                .selectCard()
            }
            .selectBottomBar {
                Button("Сохранить") { }
                    .buttonStyle(.select(fillsWidth: true))
            }
        }
        .previewDisplayName("Cards")
        
        NavigationStack {
            SelectNestedScreen(title: "Журнал") {
                SelectSectionHeader(title: "Сегодня")
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { SelectHeaderButton(title: "Готово") { } }
            }
        }
        .previewDisplayName("Button")
    }
}
