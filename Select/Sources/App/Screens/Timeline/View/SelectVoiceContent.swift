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
    
    var body: some View {
        SelectScannedMedia(source: item.content.source) {
            SelectVoicePlayer(item: item, playerState: playerState)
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
    let item: VoiceMessageRoomTimelineItem
    @ObservedObject var playerState: AudioPlayerState
    
    var body: some View {
        HStack(alignment: .top, spacing: Spacing.s8) {
            playButton
            
            VStack(alignment: .leading, spacing: Spacing.s6) {
                SelectWaveform(samples: playerState.waveform.data, progress: playerState.progress, isOutgoing: item.isOutgoing)
                    .waveformInteraction(isDragging: $isDragging,
                                         progress: playerState.progress,
                                         showCursor: playerState.showProgressIndicator,
                                         onSeek: seek)
                    .frame(height: 32)
                    .frame(maxWidth: waveformWidth)
                    // The cursor would grow out of the waveform.
                    .dynamicTypeSize(...DynamicTypeSize.large)
                    // The length under it and the time share a line.
                    .frame(minWidth: 150, maxWidth: item.isOutgoing ? max(waveformWidth, 150) : .infinity, alignment: .leading)
                    .accessibilityHidden(true)
                
                HStack(spacing: Spacing.s8) {
                    Text(SelectVoiceMessage.time(duration: playerState.duration, progress: playerState.progress))
                        .accessibilityLabel(L10n.a11yVoiceMessage(SelectVoiceMessage.format(playerState.duration)))
                        .accessibilityValue(playerState.progress > 0 ? SelectVoiceMessage.format(playerState.duration * playerState.progress) : "")
                        // In place of the waveform.
                        .accessibilityAdjustableAction(adjustPosition)
                    speedButton
                }
                .font(.select.time)
                .monospacedDigit()
                .foregroundStyle(secondaryColor)
            }
            .padding(.top, Spacing.s6)
        }
        .onChange(of: isDragging) { _, isDragging in
            if isDragging {
                pauseForDragging()
            } else {
                resumeAfterDragging()
            }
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
    
    private var waveformWidth: CGFloat {
        SelectVoiceMessage.waveformWidth(duration: playerState.duration)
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
            .frame(width: 44, height: 44)
            .background(item.isOutgoing ? .select.bubbleOwnText : .select.accent, in: Circle())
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
