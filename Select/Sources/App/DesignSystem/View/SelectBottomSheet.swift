//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The bottom sheet (Figma `Bottom sheet`, 2016:101): the title, the explanation, then a form or the actions.
/// A dangerous action uses the danger button, cancel the text or secondary one. Shown with `selectBottomSheet`.
struct SelectBottomSheet<Content: View>: View {
    let title: String
    var message: String?
    @ViewBuilder let content: Content
    
    var body: some View {
        VStack(spacing: Spacing.s16) {
            Capsule(style: .circular)
                .fill(.select.borderDivider)
                .frame(width: 40, height: 5)
                .accessibilityHidden(true)
            
            VStack(alignment: .leading, spacing: Spacing.s8) {
                Text(title)
                    .font(.select.titleSection)
                    .foregroundStyle(.select.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                if let message {
                    Text(message)
                        .font(.select.bodySecondary)
                        .foregroundStyle(.select.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            
            content
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.top, Spacing.s8)
        .padding(.bottom, Spacing.s16)
        .background(.select.bgCard,
                    in: UnevenRoundedRectangle(cornerRadii: .init(topLeading: Radius.sheet, topTrailing: Radius.sheet), style: .continuous))
    }
}

extension View {
    /// Presents a `SelectBottomSheet` as tall as its content; a taller one than the screen scrolls.
    func selectBottomSheet(isPresented: Binding<Bool>, @ViewBuilder content: @escaping () -> some View) -> some View {
        sheet(isPresented: isPresented) {
            content().modifier(SelectBottomSheetPresentation())
        }
    }
    
    /// Presents a `SelectBottomSheet` for `item`.
    func selectBottomSheet<Item: Identifiable>(item: Binding<Item?>, @ViewBuilder content: @escaping (Item) -> some View) -> some View {
        sheet(item: item) { item in
            content(item).modifier(SelectBottomSheetPresentation())
        }
    }
}

/// Sizes the sheet to its content.
struct SelectBottomSheetPresentation: ViewModifier {
    @State private var height: CGFloat = 320
    
    func body(content: Content) -> some View {
        ScrollView {
            content
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents([.height(height)])
        .presentationDragIndicator(.hidden)
        .presentationCornerRadius(Radius.sheet)
        .presentationBackground(Color.select.bgCard)
    }
}

// MARK: - Previews

struct SelectBottomSheet_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: 0) {
            Spacer()
            SelectBottomSheet(title: "Заблокировать пользователя?",
                              message: "Он не сможет писать вам лично. Группы останутся общими.") {
                Button { } label: {
                    Text("Заблокировать").frame(maxWidth: .infinity)
                }
                .buttonStyle(.select(.danger))
                
                Button { } label: {
                    Text("Отмена").frame(maxWidth: .infinity)
                }
                .buttonStyle(.select(.text))
            }
        }
        .frame(minHeight: 420)
        .background(Color.select.overlayScrim)
        .previewLayout(.sizeThatFits)
    }
}
