//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI
import WysiwygComposer

/// The Select message composer (Figma `Composer` 2014:68, «Поле ввода: …»), on the upstream composer's view model.
///
/// The attachment menu has photos, camera and files only: no polls, locations or text formatting in Select (AC-C7).
/// Typing, replies, edits, mentions and voice messages are the upstream subviews.
struct SelectComposerToolbar: View {
    @ObservedObject var context: ComposerToolbarViewModel.Context
    /// The bot isn't offered as a mention.
    var ownUserID = ""
    @FocusState private var composerFocused: Bool
    
    var body: some View {
        HStack(alignment: .bottom, spacing: Spacing.s8) {
            if context.viewState.isVoiceMessageModeActivated {
                voiceMessageContent
            } else {
                attachmentMenu
                messageComposer
            }
            trailingButton
        }
        .padding(.horizontal, Spacing.s12)
        .padding(.vertical, Spacing.s8)
        .background(Color.select.bgScreen.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) {
            CompletionSuggestionView(mediaProvider: context.mediaProvider,
                                     items: SelectBot.filter(context.viewState.suggestions, ownUserID: ownUserID),
                                     showBackgroundShadow: true) { suggestion in
                context.send(viewAction: .selectedSuggestion(suggestion))
            }
            .alignmentGuide(.top) { $0[.bottom] }
        }
        .disabled(!context.viewState.canSend)
        .alert(item: $context.alertInfo)
    }
    
    // MARK: Attachments
    
    /// An item of the attachment menu.
    struct Attachment {
        let type: ComposerAttachmentType
        let title: String
        let systemImage: String
    }
    
    /// What can be attached in Select: no polls, locations or formatting (AC-C7).
    static let attachments = [Attachment(type: .photoLibrary, title: SL10n.screenSelectComposerPhotos, systemImage: "photo"),
                              Attachment(type: .camera, title: SL10n.screenSelectComposerCamera, systemImage: "camera"),
                              Attachment(type: .file, title: SL10n.screenSelectComposerFile, systemImage: "doc")]
    
    private var attachmentMenu: some View {
        Menu {
            ForEach(Self.attachments, id: \.title) { attachment in
                Button { context.send(viewAction: .attach(attachment.type)) } label: {
                    Label(attachment.title, systemImage: attachment.systemImage)
                }
            }
        } label: {
            SelectIconView(.paperclip, size: 24)
                .foregroundStyle(.select.textSecondary)
                .frame(width: 40, height: 40)
        }
        .accessibilityLabel(SL10n.a11yAttach)
        .accessibilityIdentifier(SelectA11yIdentifiers.composerAttach)
    }
    
    // MARK: Text
    
    private var messageComposer: some View {
        MessageComposer(plainComposerText: $context.plainComposerText,
                        presendCallback: $context.presendCallback,
                        selectedRange: $context.selectedRange,
                        composerView: composerView,
                        mode: context.viewState.composerMode,
                        placeholder: SL10n.screenSelectComposerPlaceholder,
                        composerFormattingEnabled: false,
                        showResizeGrabber: false,
                        isExpanded: $context.composerExpanded) {
            sendMessage()
        } editAction: {
            // Select has no "edit the last message" shortcut: editing ends after 15 minutes.
        } pasteAction: { providers in
            context.send(viewAction: .handlePasteOrDrop(providers: providers))
        } cancellationAction: {
            switch context.viewState.composerMode {
            case .edit: context.send(viewAction: .cancelEdit)
            case .reply: context.send(viewAction: .cancelReply)
            default: break
            }
        } onAppearAction: {
            context.send(viewAction: .composerAppeared)
        }
        .onDisappear { context.send(viewAction: .composerDisappeared) }
        .environmentObject(context)
        .focused($composerFocused)
        .accessibilityIdentifier(SelectA11yIdentifiers.composerField)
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
    
    private var composerView: WysiwygComposerView {
        WysiwygComposerView(placeholder: SL10n.screenSelectComposerPlaceholder,
                            placeholderColor: .select.textSecondary,
                            viewModel: context.viewState.wysiwygViewModel,
                            itemProviderHelper: nil,
                            keyCommands: context.viewState.keyCommands) { provider in
            context.send(viewAction: .handlePasteOrDrop(providers: [provider]))
        }
    }
    
    // MARK: Send and voice
    
    @ViewBuilder
    private var trailingButton: some View {
        if context.viewState.isUploading {
            ProgressView()
                .frame(width: 40, height: 40)
        } else if context.viewState.showSendButton {
            Button(action: sendMessage) {
                SelectIconView(.arrowUp, size: 20)
                    .foregroundStyle(.select.textOnAccent)
                    .frame(width: 40, height: 40)
                    .background(.select.accent, in: Circle())
            }
            .disabled(context.viewState.sendButtonDisabled)
            .accessibilityLabel(SL10n.a11ySend)
            .accessibilityIdentifier(SelectA11yIdentifiers.composerSend)
        } else {
            VoiceMessageRecordingButton(mode: context.viewState.isVoiceMessageModeActivated ? .recording : .idle) {
                context.send(viewAction: .voiceMessage(.startRecording))
            } stopRecording: {
                context.send(viewAction: .voiceMessage(.stopRecording))
            }
            .accessibilityLabel(SL10n.a11yRecordVoice)
        }
    }
    
    @ViewBuilder
    private var voiceMessageContent: some View {
        switch context.viewState.composerMode {
        case .recordVoiceMessage(let state):
            trashButton
            VoiceMessageRecordingComposer(recorderState: state)
        case .previewVoiceMessage(let state, let waveform, let isUploading):
            trashButton
            VoiceMessagePreviewComposer(playerState: state, waveform: waveform) {
                context.send(viewAction: .voiceMessage(.startPlayback))
            } onPause: {
                context.send(viewAction: .voiceMessage(.pausePlayback))
            } onSeek: { progress in
                context.send(viewAction: .voiceMessage(.seekPlayback(progress: progress)))
            } onScrubbing: { isScrubbing in
                context.send(viewAction: .voiceMessage(.scrubPlayback(scrubbing: isScrubbing)))
            }
            .disabled(isUploading)
        default:
            EmptyView()
        }
    }
    
    private var trashButton: some View {
        VoiceMessageTrashButton {
            context.send(viewAction: .voiceMessage(.deleteRecording))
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

// MARK: - Previews

struct SelectRoomScreen_Previews: PreviewProvider, TestablePreview {
    static let viewModels = RoomScreen_Previews.makeViewModels()
    static let composerViewModel = ComposerToolbarViewModel.mock()
    
    static var previews: some View {
        NavigationStack {
            SelectRoomScreen(context: viewModels.room.context,
                             timelineContext: viewModels.timeline.context,
                             composerContext: composerViewModel.context,
                             runtime: SelectRuntime())
        }
    }
}
