//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import DSWaveformImage
import DSWaveformImageViews
import SwiftUI

/// The voice message being recorded (Figma «Запись голосового» 1:7086): the time and the sound so far.
struct SelectVoiceRecordingRow: View {
    @ScaledMetric(relativeTo: .subheadline) private var waveformHeight: CGFloat = 24
    @ObservedObject var recorderState: AudioRecorderState
    
    var body: some View {
        HStack(spacing: Spacing.s10) {
            Text(Duration.seconds(recorderState.duration).formatted(.time(pattern: .minuteSecond)))
                .font(.select.bodySecondaryEmphasis)
                .monospacedDigit()
                .foregroundStyle(.select.textPrimary)
                .fixedSize()
            WaveformLiveCanvas(samples: recorderState.waveformSamples, configuration: waveformConfiguration)
                .frame(height: waveformHeight)
        }
    }
    
    private var waveformConfiguration: Waveform.Configuration {
        .init(style: .striped(.init(color: UIColor(Color.select.accent), width: 3, spacing: Spacing.s3)), verticalScalingFactor: 1)
    }
}
