//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The recovery key: shown in 12 groups when it's created (Figma «Безопасность аккаунта», 1:110), typed into 12 boxes when
/// it's confirmed or checked (Figma «Ввод ключа восстановления», 1:2340).
///
/// Figma draws 12 words; a Matrix recovery key is 48 characters in 12 groups of 4, so the boxes hold groups.
struct SelectRecoveryKeyScreen: View {
    static let groupCount = 12
    static let groupLength = 4
    
    @Bindable var context: SecureBackupRecoveryKeyScreenViewModel.Context
    /// Copies the key instead of the upstream `copyKey`, whose toast is in English only.
    let onCopy: () -> Void
    private static let keyFieldID = "keyField"
    @FocusState private var isKeyFocused: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    var body: some View {
        content
            .navigationBarBackButtonHidden(context.viewState.isCompleted)
            .interactiveDismissDisabled()
            // Opened from the sheet of signing out, it would keep its height.
            .presentationDetents([.large])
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
                               title: context.viewState.selectCompletedTitle,
                               message: [context.viewState.subtitle, context.viewState.completionNotice].compactMap { $0 }.joined(separator: "\n\n")) {
                EmptyView()
            } buttons: {
                Button(context.viewState.selectCompletionButtonTitle) {
                    context.send(viewAction: .complete)
                }
                .buttonStyle(.select(size: .medium, fillsWidth: true))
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
        SelectTitledLayout(title: SL10n.screenSelectRecoveryKeyTitle,
                           message: SL10n.screenSelectRecoveryKeySaveMessage,
                           topPadding: 0,
                           contentSpacing: Spacing.s24) {
            if let recoveryKey = context.viewState.recoveryKey {
                VStack(spacing: Spacing.s16) {
                    CreatedKeyCard(groups: Self.groups(of: recoveryKey))
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(recoveryKey)
                        .accessibilityIdentifier(SelectA11yIdentifiers.recoveryKeyGroups)
                    keyWarning
                }
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity)
            }
        } buttons: {
            if let recoveryKey = context.viewState.recoveryKey {
                let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: Spacing.s12)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
                layout {
                    Button(action: onCopy) {
                        Label { Text(SL10n.actionSelectCopy) } icon: { SelectIconView(.copy, size: 20) }
                    }
                    .buttonStyle(.select(.secondary, size: .medium, fillsWidth: true))
                    .accessibilityIdentifier(SelectA11yIdentifiers.recoveryKeyCopy)
                    
                    ShareLink(item: recoveryKey) {
                        Label { Text(SL10n.actionSelectSave) } icon: { SelectIconView(.downloadSimple, size: 20) }
                    }
                    .buttonStyle(.select(size: .medium, fillsWidth: true))
                    .simultaneousGesture(TapGesture().onEnded { context.send(viewAction: .keySaved) })
                }
                Button(SL10n.actionSelectDone) {
                    context.send(viewAction: .confirmKeySaved)
                }
                .buttonStyle(.select(.text, size: .medium, fillsWidth: true))
                .disabled(!context.viewState.doneButtonEnabled)
                .accessibilityIdentifier(SelectA11yIdentifiers.recoveryKeySaved)
            }
        }
    }
    
    /// A rounded note without an icon, unlike the `SelectWarningBanner` of the chats.
    private var keyWarning: some View {
        Text(SL10n.screenSelectRecoveryKeyWarning)
            .font(.select.bodySecondary)
            .foregroundStyle(.select.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s12)
            .background(.select.bgWarning, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }
    
    // MARK: Key entry
    
    private var keyEntry: some View {
        SelectTitledLayout(title: SL10n.screenSelectRecoveryKeyEnterTitle,
                           message: SL10n.screenSelectRecoveryKeyEnterMessage,
                           horizontalPadding: Spacing.s24,
                           topPadding: 0) {
            ScrollViewReader { scrollView in
                keyField
                    // Above the keyboard the last groups, those being typed or just pasted, would be under the button.
                    .onChange(of: context.confirmationRecoveryKey) { scrollToKeyEnd(scrollView) }
                    .onChange(of: isKeyFocused) { scrollToKeyEnd(scrollView) }
            }
        } buttons: {
            Button(context.viewState.selectConfirmTitle) {
                isKeyFocused = false
                context.send(viewAction: context.viewState.mode == .checkRecovery ? .submitCheckedKey : .confirmKey)
            }
            .buttonStyle(.select(size: .medium, isLoading: context.viewState.keyValidity == .checking, fillsWidth: true))
            .disabled(context.confirmationRecoveryKey.isEmpty)
            .accessibilityIdentifier(SelectA11yIdentifiers.recoveryKeyConfirm)
        }
        // Scrolled to the key above the keyboard, the title goes under the bar, not through the back button.
        // Only then: an empty bar with a background would take its height and lower the title of the frame.
        .toolbarBackground(Color.select.bgScreen, for: .navigationBar)
        .toolbarBackgroundVisibility(isKeyFocused ? .visible : .automatic, for: .navigationBar)
    }
    
    private var keyField: some View {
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
                    // The key would show through between the boxes.
                    .foregroundStyle(.clear)
                    .tint(.clear)
                    .opacity(0.02)
                    .accessibilityLabel(SL10n.screenSelectRecoveryKeyEnterTitle)
                    .accessibilityIdentifier(SelectA11yIdentifiers.recoveryKeyField)
                    .onChange(of: context.confirmationRecoveryKey) {
                        context.send(viewAction: .checkedKeyChanged)
                    }
                KeyEntryBoxes(groups: Self.groups(of: context.confirmationRecoveryKey), isFocused: isKeyFocused)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            // The boxes let the taps through, and the field is one line in the middle of them.
            .contentShape(.rect)
            .onTapGesture { isKeyFocused = true }
            .selectKeepsKeyboard()
            
            if !dynamicTypeSize.isAccessibilitySize {
                keyError
            }
        }
        .id(Self.keyFieldID)
        .selectAnnouncesError(context.viewState.keyValidity == .invalid ? SL10n.screenSelectRecoveryKeyInvalid : nil)
    }
    
    private func scrollToKeyEnd(_ scrollView: ScrollViewProxy) {
        guard isKeyFocused else { return }
        withElementAnimation { scrollView.scrollTo(Self.keyFieldID, anchor: .bottom) }
    }
    
    @ViewBuilder
    private var keyError: some View {
        if context.viewState.keyValidity == .invalid {
            Text(SL10n.screenSelectRecoveryKeyInvalid)
                .font(.select.bodySecondaryEmphasis)
                .foregroundStyle(.select.danger)
        }
    }
    
    /// The key in groups of 4 characters, spaces ignored.
    static func groups(of key: String) -> [String] {
        let characters = Array(key.filter { !$0.isWhitespace })
        return stride(from: 0, to: characters.count, by: groupLength).map { start in
            String(characters[start..<min(start + groupLength, characters.count)])
        }
    }
    
    /// The index of the group being typed: the unfinished one, or the next one once it's complete.
    static func currentGroupIndex(in groups: [String]) -> Int {
        let completeCount = groups.count { $0.count == groupLength }
        return min(completeCount, groupCount - 1)
    }
}

extension SecureBackupRecoveryKeyScreenViewState {
    /// The button under the typed key: at the sign-in the key is its last step (Figma 1:2340), elsewhere the user is already in.
    var selectConfirmTitle: String {
        mode == .fixRecovery && !isModallyPresented && presentationContext == .standard ? SL10n.actionSelectSignIn : SL10n.actionSelectConfirm
    }
    
    /// The title once the key is active; upstream has no Russian for a checked and a changed key.
    var selectCompletedTitle: String {
        switch mode {
        case .setupRecovery: title
        case .checkRecovery: SL10n.screenSelectRecoveryKeyCheckedTitle
        default: SL10n.screenSelectRecoveryKeyChangedTitle
        }
    }
    
    /// The button that closes the screen; upstream has no Russian for the one that goes on signing out.
    var selectCompletionButtonTitle: String {
        switch presentationContext {
        case .standard: completionButtonTitle
        case .deviceRemoval: SL10n.screenSelectRecoveryKeyContinueSignOut
        }
    }
}

/// The groups of a new key to write down, numbered, in a card (Figma «Безопасность аккаунта», 1:110).
private struct CreatedKeyCard: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let groups: [String]
    
    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Spacing.s8), count: dynamicTypeSize.isAccessibilitySize ? 1 : 3), spacing: Spacing.s8) {
            ForEach(Array(groups.enumerated()), id: \.offset) { index, group in
                HStack(spacing: Spacing.s8) {
                    Text("\(index + 1)")
                        .font(.select.caption)
                        .foregroundStyle(.select.textSecondary)
                    // In two lines a group is easy to write down wrong.
                    Text(group)
                        .font(.select.bodyMedium)
                        .foregroundStyle(.select.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, Spacing.s12)
                .frame(minHeight: 46)
                .background(.select.bgSecondary, in: RoundedRectangle(cornerRadius: Radius.inputCompact, style: .continuous))
            }
        }
        .padding(Spacing.s12)
        .selectCard()
    }
}

/// The boxes a typed key fills group by group, numbered above (Figma «Ввод ключа восстановления», 1:2340).
private struct KeyEntryBoxes: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let groups: [String]
    let isFocused: Bool
    
    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Spacing.s12), count: dynamicTypeSize.isAccessibilitySize ? 2 : 3), spacing: Spacing.s16) {
            ForEach(0..<SelectRecoveryKeyScreen.groupCount, id: \.self) { index in
                VStack(alignment: .leading, spacing: Spacing.s6) {
                    Text("\(index + 1)")
                        .font(.select.captionMedium)
                        .foregroundStyle(.select.textSecondary)
                    box(index)
                }
            }
        }
    }
    
    private func box(_ index: Int) -> some View {
        let isCurrent = isFocused && index == SelectRecoveryKeyScreen.currentGroupIndex(in: groups)
        let shape = RoundedRectangle(cornerRadius: Radius.inputCompact, style: .continuous)
        return Text(index < groups.count ? groups[index] : "")
            .font(.select.bodyMedium)
            .foregroundStyle(.select.textPrimary)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, Spacing.s12)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(.select.bgInput, in: shape)
            .overlay {
                shape.strokeBorder(isCurrent ? Color.select.accent : .select.borderDivider, lineWidth: isCurrent ? 1.5 : 1)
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
        NavigationStack { SelectRecoveryKeyScreen(context: setupViewModel.context) { } }
            .snapshotPreferences(expect: setupViewModel.context.observe(\.viewState.recoveryKey).map { $0 != nil })
            .previewDisplayName("Created")
        NavigationStack { SelectRecoveryKeyScreen(context: emptyEntryViewModel.context) { } }
            .previewDisplayName("Empty entry")
        NavigationStack { SelectRecoveryKeyScreen(context: entryViewModel.context) { } }
            .previewDisplayName("Entry")
        NavigationStack { SelectRecoveryKeyScreen(context: invalidViewModel.context) { } }
            .snapshotPreferences(expect: invalidViewModel.context.observe(\.viewState.keyValidity).map { $0 == .invalid })
            .previewDisplayName("Invalid")
        NavigationStack { SelectRecoveryKeyScreen(context: completedViewModel.context) { } }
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
