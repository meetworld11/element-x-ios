//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The Select message composer (Figma `Composer` 2014:68, «Поле ввода: …»), on the upstream composer's view model.
///
/// Photos, camera and files can be attached only: no polls, locations or text formatting in Select (AC-C7).
/// The text field with its mentions and the voice message player are the upstream ones.
struct SelectComposerToolbar: View {
    @ObservedObject var context: ComposerToolbarViewModel.Context
    /// Has the messages being answered or edited.
    @ObservedObject var timelineContext: TimelineViewModelType.Context
    /// The chat dims its timeline while the attachments show.
    @Binding var isAttaching: Bool
    /// The bot isn't offered as a mention.
    var ownUserID = ""
    /// The roles in the group by user ID, for the mentions.
    var role: (String) -> SelectRoleBadge.Role? = { _ in nil }
    @FocusState private var composerFocused: Bool
    @State private var isAboveHomeIndicator = true
    /// The voice message is sent as soon as the recording stops.
    @State private var isSendingRecording = false
    /// `headerContent` as drawn: its change is animated for the whole screen, so the bar grows up from the field, which stays in its place.
    @State private var shownHeader: SelectComposerHeaderContent?
    
    private let impactFeedbackGenerator = UIImpactFeedbackGenerator()
    
    var body: some View {
        HStack(alignment: .bottom, spacing: Spacing.s8) {
            leadingButton
            field
        }
        .padding(.horizontal, Spacing.s12)
        .padding(.top, Spacing.s8)
        .padding(.bottom, isAboveHomeIndicator ? 0 : Spacing.s8)
        .selectComposerBar()
        .selectReadHomeIndicator($isAboveHomeIndicator)
        .overlay(alignment: .top) {
            panel
                .fixedSize(horizontal: false, vertical: true)
                .alignmentGuide(.top) { $0[.bottom] }
        }
        .disabled(!context.viewState.canSend)
        .alert(item: $context.alertInfo)
        .onChange(of: context.viewState.composerMode) { _, mode in
            isAttaching = false
            guard isSendingRecording else { return }
            isSendingRecording = false
            if case .previewVoiceMessage = mode {
                context.send(viewAction: .sendMessage)
            }
        }
        .onChange(of: headerContent, initial: true) { oldValue, newValue in
            withAnimation(oldValue == newValue ? nil : SelectMotion.composer) { shownHeader = newValue }
        }
        .onChange(of: composerFocused) { _, isFocused in
            if isFocused {
                isAttaching = false
            }
        }
    }
    
    private var field: some View {
        let isVoiceMessage = context.viewState.isVoiceMessageModeActivated
        return VStack(spacing: 0) {
            if let shownHeader {
                SelectComposerHeader(content: shownHeader, onCancel: cancelReplyOrEdit)
                    .transition(.opacity)
            }
            HStack(alignment: .bottom, spacing: Spacing.s4) {
                ZStack {
                    // Stays under the voice message, as upstream does: without the field the keyboard would close.
                    messageComposer
                        .opacity(isVoiceMessage ? 0 : 1)
                        .allowsHitTesting(!isVoiceMessage)
                        .accessibilityHidden(true, isEnabled: isVoiceMessage)
                    if isVoiceMessage {
                        voiceMessage
                    }
                }
                trailingButton
                    .transition(.scale(scale: 0.5).combined(with: .opacity))
                    .padding(Spacing.s4)
            }
        }
        .animation(SelectMotion.composer, value: context.viewState.showSendButton)
        .selectGlass(in: RoundedRectangle(cornerRadius: Radius.input, style: .continuous))
    }
    
    /// What opens over the composer.
    @ViewBuilder
    private var panel: some View {
        if isAttaching {
            SelectAttachmentPanel(attachments: Self.attachments) { type in
                isAttaching = false
                context.send(viewAction: .attach(type))
            }
            .padding(.horizontal, Spacing.s12)
            .frame(maxWidth: .infinity, alignment: .leading)
        } else if !suggestions.isEmpty {
            SelectMentionSuggestions(items: suggestions, mediaProvider: context.mediaProvider, role: role) { suggestion in
                context.send(viewAction: .selectedSuggestion(suggestion))
            }
            .padding(.horizontal, Spacing.s12)
        }
    }
    
    private var suggestions: [SuggestionItem] {
        SelectBot.filter(context.viewState.suggestions, ownUserID: ownUserID)
    }
    
    // MARK: Reply and edit
    
    private var headerContent: SelectComposerHeaderContent? {
        SelectComposerHeaderContent(mode: context.viewState.composerMode, voiceMessageReply: context.viewState.voiceMessageReply, in: timelineContext.viewState)
    }
    
    private func cancelReplyOrEdit() {
        guard let headerContent else { return }
        context.send(viewAction: headerContent.cancelAction)
    }
    
    // MARK: Attachments
    
    struct Attachment {
        let type: ComposerAttachmentType
        let title: String
        let accessibilityLabel: String
        let icon: SelectIcon
    }
    
    /// What can be attached in Select: no polls, locations or formatting (AC-C7).
    static let attachments = [Attachment(type: .photoLibrary, title: SL10n.screenSelectComposerPhoto, accessibilityLabel: SL10n.screenSelectComposerPhotos, icon: .photo),
                              Attachment(type: .camera, title: SL10n.screenSelectComposerCamera, accessibilityLabel: SL10n.screenSelectComposerCamera, icon: .camera),
                              Attachment(type: .file, title: SL10n.screenSelectComposerFile, accessibilityLabel: SL10n.screenSelectComposerFile, icon: .fileText)]
    
    /// Opens the attachments; for a voice message, deletes it.
    @ViewBuilder
    private var leadingButton: some View {
        if context.viewState.isVoiceMessageModeActivated {
            circleButton(.x) {
                context.send(viewAction: .voiceMessage(.deleteRecording))
            }
            .disabled(context.viewState.isUploading)
            .accessibilityLabel(SL10n.actionSelectCancelRecording)
        } else {
            circleButton(isAttaching ? .x : .plus) {
                isAttaching.toggle()
                composerFocused = false
            }
            .accessibilityLabel(SL10n.a11yAttach)
            .accessibilityAddTraits(isAttaching ? .isSelected : [])
            .accessibilityIdentifier(SelectA11yIdentifiers.composerAttach)
        }
    }
    
    private func circleButton(_ icon: SelectIcon, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            SelectIconView(icon, size: 22)
                .dynamicTypeSize(...DynamicTypeSize.large)
                .foregroundStyle(.select.textPrimary)
                .frame(width: 46, height: 46)
                .contentShape(Circle())
                .selectGlass(in: Circle(), isInteractive: true)
        }
        .buttonStyle(.plain)
    }
    
    // MARK: Text
    
    private var messageComposer: some View {
        MessageComposerTextField(placeholder: SL10n.screenSelectComposerPlaceholder,
                                 text: $context.plainComposerText,
                                 presendCallback: $context.presendCallback,
                                 selectedRange: $context.selectedRange,
                                 maxHeight: ComposerConstant.maxHeight,
                                 keyHandler: handleKeyPress) { providers in
            context.send(viewAction: .handlePasteOrDrop(providers: providers))
        }
        .tint(.select.accent)
        .focused($composerFocused)
        .accessibilityIdentifier(SelectA11yIdentifiers.composerField)
        .padding(.leading, Spacing.s16)
        .padding(.vertical, Spacing.s8)
        .frame(minHeight: 46)
        .contentShape(Rectangle())
        // The text is shorter than the field.
        .onTapGesture { composerFocused = true }
        .onDisappear { context.send(viewAction: .composerDisappeared) }
        .onChange(of: context.composerFocused) { _, newValue in
            if composerFocused != newValue {
                composerFocused = newValue
            }
        }
        .onChange(of: composerFocused) { _, newValue in
            context.composerFocused = newValue
        }
        .onChange(of: context.plainComposerText) {
            context.send(viewAction: .plainComposerTextChanged)
        }
        .onChange(of: context.selectedRange) {
            context.send(viewAction: .selectedTextChanged)
        }
    }
    
    /// Select has no "edit the last message" shortcut (the up arrow): editing ends after 15 minutes.
    private func handleKeyPress(_ key: UIKeyboardHIDUsage) {
        switch key {
        case .keyboardReturnOrEnter: sendMessage()
        case .keyboardEscape: cancelReplyOrEdit()
        default: break
        }
    }
    
    // MARK: Send and voice
    
    @ViewBuilder
    private var trailingButton: some View {
        if context.viewState.isUploading {
            ProgressView()
                .frame(width: 38, height: 38)
        } else if context.viewState.showSendButton {
            SelectComposerButton(kind: context.viewState.composerMode.isEdit ? .saveEdit : .send, action: sendMessage)
                .disabled(context.viewState.sendButtonDisabled)
                .accessibilityIdentifier(SelectA11yIdentifiers.composerSend)
        } else if context.viewState.isVoiceMessageModeActivated {
            SelectComposerButton(kind: .send) {
                isSendingRecording = true
                stopRecording()
            }
            .disabled(isSendingRecording)
            .accessibilityIdentifier(SelectA11yIdentifiers.composerSend)
        } else {
            SelectComposerButton(kind: .record) {
                impactFeedbackGenerator.impactOccurred()
                context.send(viewAction: .voiceMessage(.startRecording))
            }
        }
    }
    
    /// To listen to the message before sending it.
    private var stopRecordingButton: some View {
        Button(action: stopRecording) {
            Image(systemName: "stop.fill")
                .font(.select.body)
                .dynamicTypeSize(...DynamicTypeSize.large)
                .foregroundStyle(.select.danger)
                .frame(width: 24, height: 24)
                .contentShape(Rectangle().inset(by: -Spacing.s10))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(SL10n.a11ySelectStopRecording)
    }
    
    @ViewBuilder
    private var voiceMessage: some View {
        switch context.viewState.composerMode {
        case .recordVoiceMessage(let state):
            HStack(spacing: Spacing.s8) {
                stopRecordingButton
                SelectVoiceRecordingRow(recorderState: state)
            }
            .padding(.leading, Spacing.s14)
        case .previewVoiceMessage(let state, let waveform, let isUploading):
            VoiceMessagePreviewComposer(playerState: state, waveform: waveform) {
                context.send(viewAction: .voiceMessage(.startPlayback))
            } onPause: {
                context.send(viewAction: .voiceMessage(.pausePlayback))
            } onSeek: { progress in
                context.send(viewAction: .voiceMessage(.seekPlayback(progress: progress)))
            } onScrubbing: { isScrubbing in
                context.send(viewAction: .voiceMessage(.scrubPlayback(scrubbing: isScrubbing)))
            }
            .fixedSize(horizontal: false, vertical: true) // The waveform takes all the height it's offered.
            .disabled(isUploading)
        default:
            EmptyView()
        }
    }
    
    private func stopRecording() {
        impactFeedbackGenerator.impactOccurred()
        context.send(viewAction: .voiceMessage(.stopRecording))
    }
    
    private func sendMessage() {
        // Lets the text field apply the last autocorrection before sending, as upstream does.
        context.presendCallback?()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            context.send(viewAction: .sendMessage)
        }
    }
}
