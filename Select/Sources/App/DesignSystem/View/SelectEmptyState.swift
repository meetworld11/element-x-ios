//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The empty state of a list: an icon, a title and an explanation (Figma `Empty state`, 2016:109).
struct SelectEmptyState: View {
    enum Size: CGFloat {
        /// Inside a list or a search.
        case regular = 80
        /// The main content of a screen (Figma «Мои группы: пустой список» 1:3428, «Новый чат: доступ не запрошен» 1:2775).
        case large = 112
    }
    
    enum Tone {
        /// Nothing yet: there's something to do about it.
        case accent
        /// Nothing found (Figma «Каталог: ничего не найдено» 1:3388, «Новый чат: пусто» 1:3011).
        case neutral
    }
    
    let icon: SelectIcon
    /// Without a title the message is in the body size (Figma 1:3428).
    var title: String?
    var message: String?
    var size = Size.regular
    var tone = Tone.accent
    /// `bodyEmphasis` for a title alone (Figma «Каталог: пустой» 1:3350).
    var titleFont: Font = .select.titleSheet
    /// Zero for a state with a button below, 24 pt after the text (Figma «Чаты: пустой список» 1:3528).
    var verticalPadding: CGFloat = Spacing.s32
    
    var body: some View {
        VStack(spacing: Spacing.s8) {
            SelectIconBackdrop(icon,
                               size: size.rawValue,
                               color: tone == .accent ? .select.accent : .select.textSecondary,
                               fill: tone == .accent ? .select.accentSubtle : .select.bgSecondary)
                .padding(.bottom, tone == .accent ? Spacing.s16 : Spacing.s12)
            
            if let title {
                Text(title)
                    .font(titleFont)
                    .foregroundStyle(.select.textPrimary)
            }
            
            if let message {
                Text(message)
                    .font(title == nil ? .select.body : .select.bodySecondary)
                    .lineSpacing(Spacing.s2)
                    .foregroundStyle(.select.textSecondary)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: 320)
        // All the text, however little height a centred layout offers.
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, verticalPadding)
        .accessibilityElement(children: .combine)
    }
}

extension View {
    /// Centres an empty state in the free part of a scrolling screen, under its title and search.
    ///
    /// `heightShare` is the part of the scroll view the state takes: more of it when the title and the search are outside.
    func selectCenteredInScreen(heightShare: CGFloat = 0.75) -> some View {
        modifier(CenteredInScreenModifier(heightShare: heightShare))
    }
}

private struct CenteredInScreenModifier: ViewModifier {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let heightShare: CGFloat
    
    func body(content: Content) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            // As tall as its text: a share of the screen would cut it.
            content
                .frame(maxWidth: .infinity)
                .padding(.top, Spacing.s16)
        } else {
            // The share is the least height: with less room, e.g. above the keyboard, the state keeps its own and scrolls.
            ZStack {
                Color.clear
                    .containerRelativeFrame(.vertical) { height, _ in height * heightShare }
                content
                    .frame(maxWidth: .infinity)
            }
        }
    }
}

// MARK: - Previews

struct SelectEmptyState_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: 0) {
            SelectEmptyState(icon: .chatsCircle,
                             title: "Чатов пока нет",
                             message: "Откройте группу своего города или напишите кому-нибудь лично")
            SelectEmptyState(icon: .magnifyingGlass, title: "Ничего не найдено", message: "Попробуйте другое слово", tone: .neutral)
            SelectEmptyState(icon: .usersThree, title: "В этом городе пока нет групп", titleFont: .select.bodyEmphasis)
            SelectEmptyState(icon: .usersThree, message: "У вас пока нет групп. Создайте первую группу для своего города", size: .large)
        }
        .frame(maxWidth: .infinity)
        .background(Color.select.bgScreen)
        .previewLayout(.sizeThatFits)
    }
}
