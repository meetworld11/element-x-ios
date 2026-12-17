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
    /// An open group says so above the composer.
    var isOpenGroup = false
    /// The roles in the group by user ID, for the mentions.
    var role: (String) -> SelectRoleBadge.Role? = { _ in nil }
    @FocusState private var composerFocused: Bool
    @State private var isAboveHomeIndicator = true
    
    private let impactFeedbackGenerator = UIImpactFeedbackGenerator()
    
    var body: some View {
        VStack(spacing: 0) {
            if isOpenGroup {
                SelectOpenGroupNotice()
            }
            if let headerContent {
                SelectComposerHeader(content: headerContent, onCancel: cancelReplyOrEdit)
            }
            content
                .padding(.horizontal, Spacing.s12)
                .padding(.top, headerContent?.kind == .reply ? Spacing.s4 : Spacing.s8)
                .padding(.bottom, isAboveHomeIndicator ? 0 : Spacing.s8)
        }
        .selectComposerBar()
        .selectReadHomeIndicator($isAboveHomeIndicator)
        .overlay(alignment: .top) {
            panel
                .fixedSize(horizontal: false, vertical: true)
                .alignmentGuide(.top) { $0[.bottom] }
        }
        .disabled(!context.viewState.canSend)
        .alert(item: $context.alertInfo)
        .onChange(of: context.viewState.composerMode) { isAttaching = false }
        .onChange(of: composerFocused) { _, isFocused in
            if isFocused {
                isAttaching = false
            }
        }
    }
    
    private var content: some View {
        let isVoiceMessage = context.viewState.isVoiceMessageModeActivated
        return ZStack(alignment: .bottom) {
            // Stays under the voice message, as upstream does: without the field the keyboard would close.
            HStack(alignment: .bottom, spacing: Spacing.s8) {
                attachButton
                messageComposer
                if !isVoiceMessage {
                    trailingButton
                }
            }
            .opacity(isVoiceMessage ? 0 : 1)
            .allowsHitTesting(!isVoiceMessage)
            .accessibilityHidden(isVoiceMessage)
            
            if isVoiceMessage {
                voiceMessageContent
            }
        }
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
            .padding(.bottom, Spacing.s8)
        } else if !suggestions.isEmpty {
            SelectMentionSuggestions(items: suggestions, mediaProvider: context.mediaProvider, role: role) { suggestion in
                context.send(viewAction: .selectedSuggestion(suggestion))
            }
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
    
    private var attachButton: some View {
        Button {
            isAttaching.toggle()
            composerFocused = false
        } label: {
            SelectIconView(.paperclip, size: 24)
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                .foregroundStyle(isAttaching ? .select.accent : .select.textSecondary)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(SL10n.a11yAttach)
        .accessibilityAddTraits(isAttaching ? .isSelected : [])
        .accessibilityIdentifier(SelectA11yIdentifiers.composerAttach)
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
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s8)
        .frame(minHeight: 40)
        .background(.select.bgInput, in: RoundedRectangle(cornerRadius: Radius.inputCompact, style: .continuous))
        // The field is shorter than its background.
        .onTapGesture { composerFocused = true }
        .padding(.vertical, Spacing.s2)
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
                .frame(width: 44, height: 44)
        } else if context.viewState.showSendButton {
            SelectComposerButton(kind: sendButtonKind, action: sendMessage)
                .disabled(context.viewState.sendButtonDisabled)
                .accessibilityLabel(SL10n.a11ySend)
                .accessibilityIdentifier(SelectA11yIdentifiers.composerSend)
        } else if context.viewState.isVoiceMessageModeActivated {
            stopRecordingButton
        } else {
            SelectComposerButton(kind: .record) {
                impactFeedbackGenerator.impactOccurred()
                context.send(viewAction: .voiceMessage(.startRecording))
            }
            .accessibilityLabel(SL10n.a11yRecordVoice)
        }
    }
    
    private var sendButtonKind: SelectComposerButton.Kind {
        switch context.viewState.composerMode {
        case .edit: .saveEdit
        case .reply: .sendReply
        default: .send
        }
    }
    
    private var stopRecordingButton: some View {
        Button {
            impactFeedbackGenerator.impactOccurred()
            context.send(viewAction: .voiceMessage(.stopRecording))
        } label: {
            Image(systemName: "stop.fill")
                .font(.select.body)
                // The circle keeps its size, as in `SelectComposerButton`.
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                .foregroundStyle(.select.textOnBadge)
                .frame(minWidth: 44, minHeight: 44)
                .background(.select.badgeAdmin, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(SL10n.a11ySelectStopRecording)
    }
    
    /// The recording stops first and is sent after listening to it, as upstream does; there are no swipes to cancel or lock it.
    private var voiceMessageContent: some View {
        VStack(spacing: 0) {
            HStack(spacing: Spacing.s8) {
                voiceMessage
                trailingButton
            }
            Button {
                context.send(viewAction: .voiceMessage(.deleteRecording))
            } label: {
                Text(SL10n.actionSelectCancelRecording)
                    .font(.select.caption)
                    .foregroundStyle(.select.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(context.viewState.isUploading)
        }
    }
    
    @ViewBuilder
    private var voiceMessage: some View {
        switch context.viewState.composerMode {
        case .recordVoiceMessage(let state):
            SelectVoiceRecordingRow(recorderState: state)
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
            .background(.select.bgInput, in: Capsule(style: .circular))
            .disabled(isUploading)
        default:
            EmptyView()
        }
    }
    
    private func sendMessage() {
        // Lets the text field apply the last autocorrection before sending, as upstream does.
        context.presendCallback?()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            context.send(viewAction: .sendMessage)
        }
    }
}
