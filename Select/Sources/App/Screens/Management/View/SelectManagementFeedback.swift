//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

extension View {
    /// Says why an action of «Управление» failed. `isCovered` while a sheet is open: the sheet shows the alert then.
    func selectManagementFailureAlert(_ model: SelectManagementModel, isCovered: Bool = false) -> some View {
        modifier(SelectManagementFailureAlert(model: model, isCovered: isCovered))
    }
    
    /// A sheet that stays open until its action succeeds: nothing to tap meanwhile, then the alert if it failed.
    func selectManagementSheet(_ model: SelectManagementModel) -> some View {
        allowsHitTesting(!model.isWorking)
            .selectSheetDismissDisabled(model.isWorking)
            .selectManagementFailureAlert(model)
    }
}

private struct SelectManagementFailureAlert: ViewModifier {
    let model: SelectManagementModel
    let isCovered: Bool
    
    /// Stays in the alert while it closes: the model has no failure by then.
    @State private var closingFailure: String?
    
    func body(content: Content) -> some View {
        content
            .alert(model.actionFailure ?? closingFailure ?? "", isPresented: isPresented) {
                Button(SL10n.actionSelectDone) { }
            }
    }
    
    private var isPresented: Binding<Bool> {
        Binding { model.actionFailure != nil && !isCovered } set: { isPresented in
            if !isPresented, !isCovered {
                closingFailure = model.actionFailure
                model.dismissActionFailure()
            }
        }
    }
}

/// In place of a list that didn't load.
struct SelectManagementLoadError: View {
    let onRetry: () async -> Void
    
    var body: some View {
        VStack(spacing: Spacing.s24) {
            SelectEmptyState(icon: .warningCircle, title: SL10n.screenSelectGroupsErrorTitle, message: SL10n.screenSelectGroupsErrorMessage, verticalPadding: 0)
            Button(SL10n.actionSelectRetry) { Task { await onRetry() } }
                .buttonStyle(.select(size: .medium))
        }
        .selectCenteredInScreen()
    }
}

/// A word about a person or a complaint in a capsule: «Заблокирован», «Спам».
struct SelectManagementTag: View {
    let title: String
    let isDanger: Bool
    
    var body: some View {
        Text(title)
            .font(.select.captionEmphasis)
            .foregroundStyle(isDanger ? .select.danger : .select.textPrimary)
            .padding(.horizontal, Spacing.s8)
            .padding(.vertical, Spacing.s3)
            .background(isDanger ? Color.select.danger.opacity(0.1) : .select.bgSecondary, in: Capsule(style: .circular))
    }
}
