//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The bubble's content for a voice message (Figma «Личный чат: файл и голосовое» 1:6625).
///
/// The player and its actions are upstream's; a tap on the waveform or a drag of its cursor seeks.
struct SelectVoiceContent: View {
    @EnvironmentObject private var context: TimelineViewModel.Context
    let item: VoiceMessageRoomTimelineItem
    var playedVoices = SelectPlayedVoices.shared
    
    var body: some View {
        SelectScannedMedia(source: item.content.source) {
            SelectVoicePlayer(item: item, playerState: playerState, playedVoices: playedVoices)
        }
    }
    
    private var playerState: AudioPlayerState {
        context.viewState.audioPlayerStateProvider?(item.id) ?? AudioPlayerState(id: .timelineItemIdentifier(item.id),
                                                                                 title: SL10n.screenSelectReplyVoice,
                                                                                 duration: item.content.duration,
                                                                                 waveform: item.content.waveform)
    }
}

private struct SelectVoicePlayer: View {
    @EnvironmentObject private var context: TimelineViewModel.Context
    @GestureState private var isDragging = false
    @State private var resumesAfterDragging = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let item: VoiceMessageRoomTimelineItem
    @ObservedObject var playerState: AudioPlayerState
    let playedVoices: SelectPlayedVoices
    
    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s6)) : AnyLayout(HStackLayout(spacing: Spacing.s8))
        layout {
            HStack(spacing: Spacing.s8) {
                playButton
                SelectWaveform(samples: playerState.waveform.data, progress: playerState.progress, isOutgoing: item.isOutgoing)
                    .waveformInteraction(isDragging: $isDragging,
                                         progress: playerState.progress,
                                         showCursor: playerState.showProgressIndicator,
                                         onSeek: seek)
                    .frame(height: 28)
                    .frame(minWidth: 48, maxWidth: SelectVoiceMessage.waveformWidth(duration: playerState.duration))
                    // The cursor would grow out of the waveform.
                    .dynamicTypeSize(...DynamicTypeSize.large)
                    .accessibilityHidden(true)
            }
            
            HStack(spacing: Spacing.s6) {
                Text(SelectVoiceMessage.time(duration: playerState.duration, progress: playerState.progress))
                    .accessibilityLabel(L10n.a11yVoiceMessage(SelectVoiceMessage.format(playerState.duration)))
                    .accessibilityValue(accessibilityValue)
                    // In place of the waveform.
                    .accessibilityAdjustableAction(adjustPosition)
                if isStarted {
                    speedButton
                } else if isUnplayed {
                    Circle()
                        .fill(.select.accent)
                        .frame(width: 8, height: 8)
                        .accessibilityHidden(true)
                }
            }
            .font(.select.caption)
            .monospacedDigit()
            .foregroundStyle(secondaryColor)
            .fixedSize()
        }
        // The button is closer to the edge than a text.
        .padding(.leading, -Spacing.s6)
        .onChange(of: isPlaying, initial: true) { _, isPlaying in
            if isPlaying, let eventID = item.id.eventID {
                playedVoices.insert(eventID)
            }
        }
        .onChange(of: isDragging) { _, isDragging in
            if isDragging {
                pauseForDragging()
            } else {
                resumeAfterDragging()
            }
        }
    }
    
    /// Only then is the speed worth its place.
    private var isStarted: Bool {
        isPlaying || playerState.progress > 0
    }
    
    /// Someone else's message the user hasn't listened to on this iPhone.
    private var isUnplayed: Bool {
        !item.isOutgoing && playedVoices.isUnplayed(item.id.eventID, sentAt: item.timestamp)
    }
    
    private var accessibilityValue: String {
        if playerState.progress > 0 {
            SelectVoiceMessage.format(playerState.duration * playerState.progress)
        } else {
            isUnplayed ? SL10n.a11ySelectVoiceUnplayed : ""
        }
    }
    
    private var secondaryColor: Color {
        item.isOutgoing ? .select.bubbleOwnSecondary : .select.textSecondary
    }
    
    /// The speed of all voice messages, as upstream's: 1×, 1.5×, 2×, 0.5× in turn.
    private var speedButton: some View {
        Button {
            context.send(viewAction: .handleAudioPlayerAction(.changePlaybackSpeed(itemID: item.id)))
        } label: {
            Text(playerState.playbackSpeed.label)
                .padding(.horizontal, Spacing.s6)
                .padding(.vertical, Spacing.s2)
                // Any stronger, and the text loses its contrast.
                // Darker than the own bubble: on a lighter one the text would be too faint.
                .background((item.isOutgoing ? Color.select.overlayImage : secondaryColor).opacity(0.1), in: Capsule(style: .circular))
                // Reaches over the edge of the waveform, so the bubble stays as tall as in the frame.
                .contentShape(Rectangle().inset(by: -Spacing.s14))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(L10n.a11yPlaybackSpeed)
        .accessibilityValue(playerState.playbackSpeed.label)
    }
    
    private var playButton: some View {
        Button(action: playPause) {
            Group {
                if isLoading {
                    ProgressView()
                        .tint(item.isOutgoing ? .select.bubbleOwn : .select.textOnAccent)
                } else {
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.select.body)
                        .foregroundStyle(item.isOutgoing ? .select.bubbleOwn : .select.textOnAccent)
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .frame(width: 40, height: 40)
            .background(item.isOutgoing ? .select.bubbleOwnText : .select.accent, in: Circle())
            .contentShape(Rectangle().inset(by: -Spacing.s4))
        }
        .buttonStyle(.plain)
        .disabled(isLoading)
        .accessibilityLabel(isPlaying ? L10n.a11yPause : L10n.a11yPlay)
    }
    
    private var isPlaying: Bool {
        playerState.playerButtonPlaybackState == .playing
    }
    
    private var isLoading: Bool {
        playerState.playerButtonPlaybackState == .loading
    }
    
    private func playPause() {
        context.send(viewAction: .handleAudioPlayerAction(.playPause(itemID: item.id)))
    }
    
    private func seek(to progress: Double) {
        context.send(viewAction: .handleAudioPlayerAction(.seek(itemID: item.id, progress: progress)))
    }
    
    private func adjustPosition(_ direction: AccessibilityAdjustmentDirection) {
        switch direction {
        case .increment: seek(to: SelectVoiceMessage.progress(after: playerState.progress, isForward: true))
        case .decrement: seek(to: SelectVoiceMessage.progress(after: playerState.progress, isForward: false))
        @unknown default: break
        }
    }
    
    private func pauseForDragging() {
        guard playerState.playbackState == .playing else { return }
        resumesAfterDragging = true
        playPause()
    }
    
    private func resumeAfterDragging() {
        guard resumesAfterDragging else { return }
        resumesAfterDragging = false
        playPause()
    }
}

/// As many bars as fit; the ones still to play are pale.
private struct SelectWaveform: View {
    private static let barWidth: CGFloat = 3
    private static let minBarHeight: CGFloat = 6
    
    let samples: [UInt16]
    let progress: Double
    let isOutgoing: Bool
    
    var body: some View {
        Canvas { canvas, size in
            let step = Self.barWidth + Spacing.s2
            let levels = SelectVoiceMessage.levels(of: samples, count: Int((size.width + Spacing.s2) / step))
            for (index, level) in levels.enumerated() {
                let height = Self.minBarHeight + (size.height - Self.minBarHeight) * level
                let bar = CGRect(x: CGFloat(index) * step, y: (size.height - height) / 2, width: Self.barWidth, height: height)
                let isPlayed = (Double(index) + 0.5) / Double(levels.count) <= progress
                canvas.fill(Path(roundedRect: bar, cornerRadius: Self.barWidth / 2), with: .color(isPlayed ? color : color.opacity(0.4)))
            }
        }
    }
    
    private var color: Color {
        isOutgoing ? .select.bubbleOwnText : .select.accent
    }
}

// MARK: - Previews

struct SelectVoiceContent_Previews: PreviewProvider, TestablePreview {
    static let viewModel = TimelineViewModel.mock
    static let playedVoices = SelectPlayedVoices(userDefaults: UserDefaults(suiteName: "SelectVoiceContent_Previews") ?? .standard, start: .distantPast)
    
    static var previews: some View {
        VStack(alignment: .leading, spacing: Spacing.s12) {
            bubble(isOutgoing: false, duration: 14)
            bubble(isOutgoing: false, duration: 120)
            bubble(isOutgoing: true, duration: 9)
        }
        .frame(maxWidth: 289)
        .padding(Spacing.s16)
        .background(.select.bgTimeline)
        .environmentObject(viewModel.context)
        .previewLayout(.sizeThatFits)
        .previewDisplayName("Not played")
    }
    
    private static func bubble(isOutgoing: Bool, duration: TimeInterval) -> some View {
        SelectMessageBubble(direction: isOutgoing ? .outgoing : .incoming, time: "12:24", timePlacement: .beside) {
            SelectVoiceContent(item: item(isOutgoing: isOutgoing, duration: duration), playedVoices: playedVoices)
        }
    }
    
    private static func item(isOutgoing: Bool, duration: TimeInterval) -> VoiceMessageRoomTimelineItem {
        .init(id: .event(uniqueID: .init("\(duration)"), eventOrTransactionID: .eventID("$voice\(duration)")),
              timestamp: .mock,
              isOutgoing: isOutgoing,
              isEditable: false,
              canBeRepliedTo: true,
              sender: .init(id: "@anna:select.test", displayName: "Анна Смирнова"),
              content: .init(filename: "voice.ogg",
                             duration: duration,
                             waveform: .mockWaveform,
                             source: nil,
                             fileSize: nil,
                             contentType: .audio))
    }
}
