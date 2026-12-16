//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A full-screen status: an icon in a circle, a title and a message, optional details, buttons at the bottom
/// and the terms of service link (Figma «Аккаунт заблокирован» 1:2240, «Сеанс завершён» 2041:2).
struct SelectStatusLayout<Details: View, Buttons: View>: View {
    enum Tone {
        case accent
        case danger
    }
    
    let icon: SelectIcon
    var tone = Tone.accent
    let title: String
    let message: String
    var termsURL: URL?
    @ViewBuilder var details: Details
    @ViewBuilder var buttons: Buttons
    
    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: Spacing.s16) {
                    SelectIconView(icon, size: 40)
                        .foregroundStyle(toneColor)
                        .frame(width: 88, height: 88)
                        .background(toneColor.opacity(0.12), in: Circle())
                        .padding(.bottom, Spacing.s16)
                        .accessibilityHidden(true)
                    
                    Text(title)
                        .font(.select.titleLarge)
                        .foregroundStyle(.select.textPrimary)
                        .multilineTextAlignment(.center)
                        .accessibilityAddTraits(.isHeader)
                    Text(message)
                        .font(.select.bodySecondary)
                        .foregroundStyle(.select.textSecondary)
                        .multilineTextAlignment(.center)
                    
                    details
                        .padding(.top, Spacing.s16)
                }
                // Without buttons nothing else stretches the screen.
                .frame(maxWidth: .infinity)
                .padding(.horizontal, Spacing.s16)
                .padding(.top, Spacing.s32 * 2)
            }
            .scrollBounceBehavior(.basedOnSize)
            
            VStack(spacing: Spacing.s12) {
                buttons
                if let termsURL {
                    Link(SL10n.actionSelectTerms, destination: termsURL)
                        .font(.select.bodySecondary)
                        .underline()
                        .foregroundStyle(.select.accent)
                        .padding(.top, Spacing.s8)
                }
            }
            .padding(.horizontal, Spacing.s16)
            .padding(.bottom, Spacing.s8)
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
    }
    
    private var toneColor: Color {
        switch tone {
        case .accent: .select.accent
        case .danger: .select.danger
        }
    }
}

// MARK: - Previews

struct SelectStatusLayout_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        SelectStatusLayout(icon: .lock, tone: .danger, title: "Сеанс завершён",
                           message: "Войдите снова по номеру телефона.",
                           termsURL: "https://select.test/terms") {
            EmptyView()
        } buttons: {
            Button("Войти снова") { }
                .buttonStyle(.select(fillsWidth: true))
        }
    }
}
