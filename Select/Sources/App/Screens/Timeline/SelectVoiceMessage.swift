//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// The numbers a voice message shows (Figma 1:6625).
enum SelectVoiceMessage {
    /// The length, and how much of it has been played: «0:14», «0:06 из 0:14».
    static func time(duration: TimeInterval, progress: Double) -> String {
        guard progress > 0 else { return format(duration) }
        return SL10n.screenSelectTimelineVoiceProgress(format(duration * progress), format(duration))
    }
    
    /// Where a VoiceOver swipe up or down moves the playback: a tenth of the message, as in the system sliders.
    static func progress(after progress: Double, isForward: Bool) -> Double {
        min(max(progress + (isForward ? 0.1 : -0.1), 0), 1)
    }
    
    /// The heights of the waveform's bars from 0 to 1, where 1 is the loudest moment of this message.
    static func levels(of samples: [UInt16], count: Int) -> [Double] {
        guard count > 0 else { return [] }
        guard let peak = samples.max(), peak > 0 else { return Array(repeating: 0, count: count) }
        return (0..<count).map { Double(samples[$0 * samples.count / count]) / Double(peak) }
    }
    
    /// About 9 pt a second, as in the frame: 130 pt for 14 seconds, 80 for 9.
    static func waveformWidth(duration: TimeInterval) -> CGFloat {
        min(max(duration * 9, 80), 200)
    }
    
    static func format(_ duration: TimeInterval) -> String {
        let duration = Duration.seconds(duration.rounded())
        return duration.formatted(.time(pattern: duration >= .seconds(3600) ? .hourMinuteSecond : .minuteSecond))
    }
}
