//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The recovery key: shown in 12 groups when it's created (Figma «Ключ восстановления»), typed into 12 boxes when
/// it's confirmed or checked (Figma «Ввод ключа восстановления», 1:2340).
///
/// Figma draws 12 words; a Matrix recovery key is 48 characters in 12 groups of 4, so the boxes hold groups.
struct SelectRecoveryKeyScreen: View {
    static let groupCount = 12
    static let groupLength = 4
    
    @Bindable var context: SecureBackupRecoveryKeyScreenViewModel.Context
    @FocusState private var isKeyFocused: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    var body: some View {
        content
            .navigationBarBackButtonHidden(context.viewState.isCompleted)
            .interactiveDismissDisabled()
            .toolbar {
                if context.viewState.isModallyPresented, !context.viewState.isCompleted {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(SL10n.actionSelectCancel) {
                            context.send(viewAction: .cancel)
                        }
                    }
                }
            }
            .alert(item: $context.alertInfo)
    }
    
    @ViewBuilder
    private var content: some View {
        if context.viewState.isCompleted {
            SelectStatusLayout(icon: .checkCircle,
                               title: context.viewState.title,
                               message: [context.viewState.subtitle, context.viewState.completionNotice].compactMap { $0 }.joined(separator: "\n\n")) {
                EmptyView()
            } buttons: {
                Button(context.viewState.completionButtonTitle) {
                    context.send(viewAction: .complete)
                }
                .buttonStyle(.select(fillsWidth: true))
                .accessibilityIdentifier(SelectA11yIdentifiers.recoveryKeyDone)
            }
        } else {
            switch context.viewState.mode {
            case .setupRecovery, .changeRecovery:
                createdKey
            case .fixRecovery, .checkRecovery, .unknown:
                keyEntry
            }
        }
    }
    
    // MARK: Created key
    
    private var createdKey: some View {
        SelectTitledLayout(title: SL10n.screenSelectRecoveryKeyTitle, message: SL10n.screenSelectRecoveryKeySaveMessage) {
            if let recoveryKey = context.viewState.recoveryKey {
                groupGrid(Self.groups(of: recoveryKey), isEditing: false)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(recoveryKey)
                    .accessibilityIdentifier(SelectA11yIdentifiers.recoveryKeyGroups)
                SelectWarningBanner(text: SL10n.screenSelectRecoveryKeyWarning)
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity)
            }
        } buttons: {
            if let recoveryKey = context.viewState.recoveryKey {
                let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: Spacing.s12)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
                layout {
                    Button {
                        context.send(viewAction: .copyKey)
                    } label: {
                        Label { Text(SL10n.actionSelectCopy) } icon: { SelectIconView(.copy, size: 20) }
                    }
                    .buttonStyle(.select(.secondary, fillsWidth: true))
                    .accessibilityIdentifier(SelectA11yIdentifiers.recoveryKeyCopy)
                    
                    ShareLink(item: recoveryKey) {
                        Label { Text(SL10n.actionSelectSave) } icon: { SelectIconView(.downloadSimple, size: 20) }
                    }
                    .buttonStyle(.select(fillsWidth: true))
                    .simultaneousGesture(TapGesture().onEnded { context.send(viewAction: .keySaved) })
                }
                Button(SL10n.actionSelectDone) {
                    context.send(viewAction: .confirmKeySaved)
                }
                .buttonStyle(.select(.text, fillsWidth: true))
                .disabled(!context.viewState.doneButtonEnabled)
                .accessibilityIdentifier(SelectA11yIdentifiers.recoveryKeySaved)
            }
        }
    }
    
    // MARK: Key entry
    
    private var keyEntry: some View {
        SelectTitledLayout(title: SL10n.screenSelectRecoveryKeyEnterTitle, message: SL10n.screenSelectRecoveryKeyEnterMessage) {
            VStack(alignment: .leading, spacing: Spacing.s12) {
                // At accessibility sizes the groups take more than the screen, and an error below them wouldn't be seen.
                if dynamicTypeSize.isAccessibilitySize {
                    keyError
                }
                ZStack {
                    // The real input: invisible, so the boxes show the groups; a pasted key fills them all.
                    TextField("", text: $context.confirmationRecoveryKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($isKeyFocused)
                        .opacity(0.02)
                        .accessibilityLabel(SL10n.screenSelectRecoveryKeyEnterTitle)
                        .accessibilityIdentifier(SelectA11yIdentifiers.recoveryKeyField)
                        .onChange(of: context.confirmationRecoveryKey) {
                            context.send(viewAction: .checkedKeyChanged)
                        }
                    groupGrid(Self.groups(of: context.confirmationRecoveryKey), isEditing: true)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                .onTapGesture { isKeyFocused = true }
                
                if !dynamicTypeSize.isAccessibilitySize {
                    keyError
                }
            }
        } buttons: {
            Button(SL10n.actionSelectConfirm) {
                isKeyFocused = false
                context.send(viewAction: context.viewState.mode == .checkRecovery ? .submitCheckedKey : .confirmKey)
            }
            .buttonStyle(.select(isLoading: context.viewState.keyValidity == .checking, fillsWidth: true))
            .disabled(context.confirmationRecoveryKey.isEmpty)
            .accessibilityIdentifier(SelectA11yIdentifiers.recoveryKeyConfirm)
        }
    }
    
    @ViewBuilder
    private var keyError: some View {
        if context.viewState.keyValidity == .invalid {
            Text(SL10n.screenSelectRecoveryKeyInvalid)
                .font(.select.bodySecondaryEmphasis)
                .foregroundStyle(.select.danger)
        }
    }
    
    private func groupGrid(_ groups: [String], isEditing: Bool) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Spacing.s8), count: dynamicTypeSize.isAccessibilitySize ? 1 : 3), spacing: Spacing.s8) {
            ForEach(0..<Self.groupCount, id: \.self) { index in
                HStack(spacing: Spacing.s4) {
                    Text("\(index + 1)")
                        .font(.select.caption)
                        .foregroundStyle(.select.textSecondary)
                    Text(index < groups.count ? groups[index] : "")
                        .font(.select.body.monospaced())
                        .foregroundStyle(.select.textPrimary)
                        .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, Spacing.s8)
                .frame(minHeight: 40)
                .background(.select.bgInput, in: Capsule(style: .circular))
                .overlay {
                    if isEditing, isKeyFocused, index == min(groups.count, Self.groupCount - 1) {
                        Capsule(style: .circular)
                            .strokeBorder(Color.select.accent, lineWidth: 1.5)
                    }
                }
            }
        }
        .padding(isEditing ? 0 : Spacing.s8)
        .background(isEditing ? Color.clear : .select.bgCard, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }
    
    /// The key in groups of 4 characters, spaces ignored.
    static func groups(of key: String) -> [String] {
        let characters = Array(key.filter { !$0.isWhitespace })
        return stride(from: 0, to: characters.count, by: groupLength).map { start in
            String(characters[start..<min(start + groupLength, characters.count)])
        }
    }
}

// MARK: - Previews

struct SelectRecoveryKeyScreen_Previews: PreviewProvider, TestablePreview {
    static let key = "EsTM njec uHYA vtFh rzWF 6ofo z3kC 4XeH Z4bD sbe3 swPA Lgxh"
    static let setupViewModel = makeViewModel(recoveryState: .disabled, key: key)
    static let emptyEntryViewModel = makeViewModel(recoveryState: .incomplete)
    static let entryViewModel = makeViewModel(recoveryState: .incomplete, enteredKey: "EsTMnjecuHYAvtFh")
    static let invalidViewModel = makeViewModel(recoveryState: .enabled, isCheckingKey: true, enteredKey: "EsTM", checkResult: .failure(.failedConfirmingRecoveryKey))
    static let completedViewModel = makeViewModel(recoveryState: .enabled, isCheckingKey: true, enteredKey: key)
    
    static var previews: some View {
        NavigationStack { SelectRecoveryKeyScreen(context: setupViewModel.context) }
            .snapshotPreferences(expect: setupViewModel.context.observe(\.viewState.recoveryKey).map { $0 != nil })
            .previewDisplayName("Created")
        NavigationStack { SelectRecoveryKeyScreen(context: emptyEntryViewModel.context) }
            .previewDisplayName("Empty entry")
        NavigationStack { SelectRecoveryKeyScreen(context: entryViewModel.context) }
            .previewDisplayName("Entry")
        NavigationStack { SelectRecoveryKeyScreen(context: invalidViewModel.context) }
            .snapshotPreferences(expect: invalidViewModel.context.observe(\.viewState.keyValidity).map { $0 == .invalid })
            .previewDisplayName("Invalid")
        NavigationStack { SelectRecoveryKeyScreen(context: completedViewModel.context) }
            .snapshotPreferences(expect: completedViewModel.context.observe(\.viewState.isCompleted))
            .previewDisplayName("Completed")
    }
    
    static func makeViewModel(recoveryState: SecureBackupRecoveryState,
                              key: String? = nil,
                              isCheckingKey: Bool = false,
                              enteredKey: String? = nil,
                              checkResult: Result<Void, SecureBackupControllerError> = .success(())) -> SecureBackupRecoveryKeyScreenViewModel {
        let backupController = SecureBackupControllerMock(.init(recoveryState: recoveryState))
        if let key {
            backupController.generateRecoveryKeyReturnValue = key
        }
        backupController.checkRecoveryKeyReturnValue = checkResult
        let viewModel = SecureBackupRecoveryKeyScreenViewModel(secureBackupController: backupController,
                                                               userIndicatorController: UserIndicatorControllerMock(),
                                                               isModallyPresented: false,
                                                               isCheckingKey: isCheckingKey)
        if let enteredKey {
            viewModel.context.confirmationRecoveryKey = enteredKey
            if isCheckingKey {
                viewModel.context.send(viewAction: .submitCheckedKey)
            }
        }
        return viewModel
    }
}
