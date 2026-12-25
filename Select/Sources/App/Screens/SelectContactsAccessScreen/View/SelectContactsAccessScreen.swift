//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
import SwiftUI

/// The access to the address book, offered once after the registration.
struct SelectContactsAccessScreen: View {
    let onAllow: () -> Void
    let onSkip: () -> Void
    
    var body: some View {
        SelectStatusLayout(icon: .addressBook,
                           title: SL10n.screenSelectContactsAccessTitle,
                           message: SL10n.screenSelectContactsAccessMessage,
                           topPadding: Spacing.s32 + Spacing.s8) {
            SelectListRow(title: SL10n.screenSelectContactsAccessHashes, icon: .lockSimple, subtitle: SL10n.screenSelectContactsAccessConsent)
                .fixedSize(horizontal: false, vertical: true)
                .selectCard(fill: .select.bgGrouped)
        } buttons: {
            Button(SL10n.actionSelectAllowAccess, action: onAllow)
                .buttonStyle(.select(size: .medium, fillsWidth: true))
                .accessibilityIdentifier(SelectA11yIdentifiers.contactsAccessAllow)
            Button(SL10n.actionSelectSkip, action: onSkip)
                .buttonStyle(.select(.text, size: .medium, fillsWidth: true, isEmphasized: true))
                .accessibilityIdentifier(SelectA11yIdentifiers.contactsAccessSkip)
        }
    }
}

extension View {
    /// Covers the home screen with «Доступ к контактам» when `model` offers it.
    func selectContactsAccess(_ model: SelectContactsAccessModel?, runtime: SelectRuntime) -> some View {
        modifier(SelectContactsAccessModifier(model: model, runtime: runtime))
    }
}

private struct SelectContactsAccessModifier: ViewModifier {
    let model: SelectContactsAccessModel?
    let runtime: SelectRuntime
    @State private var isOnScreen = false
    @State private var recoveryState = SecureBackupRecoveryState.unknown
    
    /// The key is already set up while its sheet still shows it, and a second presentation would fail.
    private var isHomeOpen: Bool {
        isOnScreen && !runtime.isShowingRecoveryKey
    }
    
    func body(content: Content) -> some View {
        content
            .onAppear { isOnScreen = true }
            .onDisappear { isOnScreen = false }
            .onReceive(runtime.sessionContext?.sessionSecurityState.receive(on: DispatchQueue.main).eraseToAnyPublisher() ?? Empty().eraseToAnyPublisher()) {
                recoveryState = $0.recoveryState
            }
            .onChange(of: isHomeOpen) { offerIfNeeded() }
            .onChange(of: recoveryState) { offerIfNeeded() }
            .fullScreenCover(isPresented: .constant(model?.isPresented == true)) {
                SelectContactsAccessScreen {
                    Task { await model?.allow() }
                } onSkip: {
                    model?.skip()
                }
            }
    }
    
    private func offerIfNeeded() {
        model?.offerIfNeeded(isHomeOpen: isHomeOpen, recoveryState: recoveryState)
    }
}

// MARK: - Previews

struct SelectContactsAccessScreen_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        SelectContactsAccessScreen { } onSkip: { }
    }
}
