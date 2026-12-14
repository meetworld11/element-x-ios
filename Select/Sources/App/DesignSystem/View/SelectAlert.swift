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
            
            HStack(spacing: 0) {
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
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(.select.borderDivider)
                    .frame(height: 1)
            }
            .padding(.top, Spacing.s4)
        }
        .multilineTextAlignment(.center)
        .padding([.horizontal, .top], Spacing.s16)
        .frame(width: 270)
        .background(.select.bgCard, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .selectShadow(SelectShadow.menu)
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
