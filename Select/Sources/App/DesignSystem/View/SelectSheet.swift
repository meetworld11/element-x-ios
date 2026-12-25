//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// How tall a sheet is. At the accessibility text sizes `fraction` and `fixed` take the whole screen.
enum SelectSheetHeight: Equatable {
    /// As tall as the content, which scrolls once it's taller than the screen.
    case content
    /// A share of the screen's height between the safe areas.
    case fraction(CGFloat)
    /// Points above the home indicator.
    case fixed(CGFloat)
}

extension View {
    /// Presents a sheet attached to the left, right and bottom edges of the screen, with only the top corners rounded.
    ///
    /// Use it instead of `sheet` with detents: since iOS 26 the system insets every sheet that isn't full height.
    /// It closes by a swipe down, a tap above it, VoiceOver's escape and `dismiss`.
    func selectSheet(isPresented: Binding<Bool>,
                     height: SelectSheetHeight = .content,
                     background: Color = .select.bgCard,
                     @ViewBuilder content: @escaping () -> some View) -> some View {
        let item = Binding<SelectSheetFlag?> { isPresented.wrappedValue ? .shown : nil } set: { isPresented.wrappedValue = $0 != nil }
        return selectSheet(item: item, height: height, background: background) { _ in content() }
    }
    
    /// Presents a sheet for `item`; another item replaces the content of the open sheet.
    func selectSheet<Item: Identifiable>(item: Binding<Item?>,
                                         height: SelectSheetHeight = .content,
                                         background: Color = .select.bgCard,
                                         @ViewBuilder content: @escaping (Item) -> some View) -> some View {
        modifier(SelectSheetPresentation(item: item, height: height, background: background, sheetContent: content))
    }
    
    /// Keeps the `selectSheet` that contains the view open on a swipe and a tap above it.
    func selectSheetDismissDisabled(_ isDisabled: Bool) -> some View {
        preference(key: SelectSheetDismissDisabledKey.self, value: isDisabled)
    }
}

/// The sheet itself over a scrim, sliding in when it appears and out when `isPresented` becomes `false`.
/// With Reduce Motion it fades instead.
///
/// Shown by `selectSheet`; on its own it's the content of a transparent full screen cover.
struct SelectSheetContainer<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    let isPresented: Bool
    var height = SelectSheetHeight.content
    var background = Color.select.bgCard
    /// The user wants to close the sheet.
    let onClose: () -> Void
    /// The sheet has left the screen.
    let onClosed: () -> Void
    @ViewBuilder let content: Content
    
    @State private var isShown = false
    @State private var isDismissDisabled = false
    @State private var contentHeight: CGFloat = 0
    @State private var screenHeight: CGFloat = 0
    /// Read off the still container: while the sheet slides, its own inset changes with its position, and so would its height.
    @State private var bottomInset: CGFloat?
    @GestureState(resetTransaction: Transaction(animation: .smooth(duration: 0.4))) private var dragOffset: CGFloat = 0
    
    var body: some View {
        ZStack(alignment: .bottom) {
            Color.select.overlayScrim
                .opacity(isShown ? 1 : 0)
                .ignoresSafeArea()
                .onTapGesture(perform: close)
                .accessibilityHidden(true)
            sheet
                .visualEffect { [isShown, dragOffset, reduceMotion] view, geometry in
                    view.offset(y: isShown || reduceMotion ? dragOffset : geometry.size.height + geometry.safeAreaInsets.bottom)
                }
                .opacity(isShown || !reduceMotion ? 1 : 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { screenHeight = $0 }
        .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.bottom } action: { bottomInset = $0 }
        .accessibilityElement(children: .contain)
        // Not while it slides out: the screen below is already in use.
        .accessibilityAddTraits(isShown ? .isModal : [])
        .accessibilityAction(.escape, close)
        .onPreferenceChange(SelectSheetDismissDisabledKey.self) { isDismissDisabled = $0 }
        // Slides in at its final height.
        .onChange(of: isPresented && isMeasured, initial: true) { _, isReady in
            if isReady {
                // Without a bounce: above its place the sheet would uncover the bottom edge of the screen.
                withAnimation(.smooth(duration: 0.4)) { isShown = true }
            }
        }
        // Also at once, when it was closed before it appeared: the cover would stay, invisible, over the screen.
        .onChange(of: isPresented, initial: true) { _, isPresented in
            if !isPresented {
                hide()
            }
        }
    }
    
    private var isMeasured: Bool {
        bottomInset != nil && (height == .content ? contentHeight > 0 : screenHeight > 0)
    }
    
    private var isAboveHomeIndicator: Bool {
        bottomInset.map(isHomeIndicatorInset) ?? true
    }
    
    private var maxHeight: CGFloat {
        switch height {
        case .content: contentHeight
        case .fraction(let share): dynamicTypeSize.isAccessibilitySize ? .infinity : (screenHeight * share).rounded()
        case .fixed(let height): dynamicTypeSize.isAccessibilitySize ? .infinity : height
        }
    }
    
    private var sheet: some View {
        sizedContent
            .environment(\.isAboveHomeIndicator, isAboveHomeIndicator)
            .frame(maxWidth: .infinity, maxHeight: maxHeight)
            // By the measured inset: `ignoresSafeArea` does nothing when the edge is a fraction of a point away.
            .background { shape.fill(background).padding(.bottom, -(bottomInset ?? 0)) }
            // Lists scroll under the home indicator, not over the rounded corners.
            .mask { shape.padding(.bottom, -(bottomInset ?? 0)) }
            .padding(.top, Spacing.s8)
            .gesture(swipeDown, isEnabled: !isDismissDisabled)
    }
    
    @ViewBuilder
    private var sizedContent: some View {
        if height == .content {
            ScrollView {
                content
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0.rounded(.up) }
            }
            .scrollBounceBehavior(.basedOnSize)
        } else {
            content
        }
    }
    
    private var shape: some Shape {
        UnevenRoundedRectangle(cornerRadii: .init(topLeading: Radius.sheet, topTrailing: Radius.sheet), style: .continuous)
    }
    
    private var swipeDown: some Gesture {
        DragGesture(coordinateSpace: .global)
            .updating($dragOffset) { value, offset, _ in
                offset = max(0, value.translation.height)
            }
            .onEnded { value in
                if value.predictedEndTranslation.height > 160 {
                    close()
                }
            }
    }
    
    private func close() {
        guard !isDismissDisabled else { return }
        onClose()
    }
    
    private func hide() {
        guard isShown else {
            onClosed()
            return
        }
        // Quicker than in: until it's gone, the cover takes the taps on the screen below.
        withAnimation(.smooth(duration: 0.2)) {
            isShown = false
        } completion: {
            // Unless it was opened again meanwhile.
            if !isShown {
                onClosed()
            }
        }
    }
}

private struct SelectSheetPresentation<Item: Identifiable, SheetContent: View>: ViewModifier {
    @Binding var item: Item?
    let height: SelectSheetHeight
    let background: Color
    @ViewBuilder let sheetContent: (Item) -> SheetContent
    
    /// The item on screen: it outlives `item` while the sheet slides out.
    @State private var shownItem: Item?
    
    func body(content: Content) -> some View {
        content
            // Otherwise VoiceOver would reach the screen below through the transparent cover.
            .accessibilityHidden(true, isEnabled: shownItem != nil)
            .onChange(of: item?.id, initial: true) {
                if let item {
                    setShownItem(item)
                }
            }
            .fullScreenCover(isPresented: isCovered) {
                if let shownItem {
                    SelectSheetContainer(isPresented: item != nil, height: height, background: background) {
                        item = nil
                    } onClosed: {
                        setShownItem(nil)
                    } content: {
                        // The live item while it's there, so that the content follows its changes.
                        sheetContent(item ?? shownItem)
                            .id(shownItem.id)
                    }
                    .presentationBackground(.clear)
                }
            }
    }
    
    /// `dismiss` in the content only asks to close: the cover goes once the sheet has slid out.
    private var isCovered: Binding<Bool> {
        Binding { shownItem != nil } set: { isCovered in
            if !isCovered {
                item = nil
            }
        }
    }
    
    /// Without the cover's own animation: the sheet has one.
    private func setShownItem(_ item: Item?) {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { shownItem = item }
    }
}

private enum SelectSheetFlag: Identifiable {
    case shown
    
    var id: Self {
        self
    }
}

private struct SelectSheetDismissDisabledKey: PreferenceKey {
    static let defaultValue = false
    
    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

extension EnvironmentValues {
    /// Whether the sheet ends above the home indicator, which is enough space below its content.
    @Entry var isAboveHomeIndicator = false
}
