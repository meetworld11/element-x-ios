//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The alert for errors that need a decision (Figma `Alert`, 2016:93): 270 pt wide, the actions side by side.
///
/// Screens keep presenting errors with `AlertInfo`; this view is the Select look for a custom overlay.
struct SelectAlert: View {
    struct Action {
        let title: String
        /// The preferred action is semibold.
        var isPreferred = false
        let perform: () -> Void
    }
    
    let title: String
    let message: String
    let actions: [Action]
    
    var body: some View {
        VStack(spacing: Spacing.s8) {
            Text(title)
                .font(.select.bodyEmphasis)
                .foregroundStyle(.select.textPrimary)
            Text(message)
                .font(.select.bodySecondary)
                .foregroundStyle(.select.textSecondary)
            
            AlertActions(actions: actions)
                .overlay(alignment: .top) { SelectDivider() }
                .padding(.top, Spacing.s4)
        }
        .multilineTextAlignment(.center)
        .padding([.horizontal, .top], Spacing.s16)
        .frame(width: 270)
        // The shadow is the card's: on the whole view the text would cast one too.
        .background {
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .fill(.select.bgCard)
                .selectShadow(SelectShadow.menu)
        }
    }
}

/// The buttons in a row, or one under another at the accessibility sizes, where two titles don't fit side by side.
private struct AlertActions: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let actions: [SelectAlert.Action]
    
    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))
        layout {
            ForEach(actions.indices, id: \.self) { index in
                let action = actions[index]
                Button(action: action.perform) {
                    Text(action.title)
                        .font(action.isPreferred ? .select.bodyEmphasis : .select.body)
                        .foregroundStyle(.select.accent)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Spacing.s12)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - Previews

struct SelectAlert_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        SelectAlert(title: "Не удалось отправить",
                    message: "Проверьте соединение и попробуйте снова.",
                    actions: [.init(title: "Отмена") { }, .init(title: "Повторить", isPreferred: true) { }])
            .padding(Spacing.s24)
            .background(Color.select.overlayScrim)
            .previewLayout(.sizeThatFits)
    }
}
