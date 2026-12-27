//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The animations of the chat: short springs that start at once. None under tests or with Reduce Motion.
enum SelectMotion {
    /// The message menu opens.
    static var open: Animation {
        .spring(duration: 0.32, bounce: 0.22).disabledDuringTests()
    }
    
    /// The message menu closes, or a swiped message goes back.
    static var close: Animation {
        .spring(duration: 0.24, bounce: 0).disabledDuringTests()
    }
    
    /// A finger rests on a message. The delay keeps taps and scrolls still.
    static var press: Animation {
        .easeOut(duration: 0.2).delay(0.08).disabledDuringTests()
    }
    
    /// A bubble makes room for a reaction: without a bounce, which would take it out of its margin.
    static var resize: Animation {
        .spring(duration: 0.26, bounce: 0).disabledDuringTests()
    }
    
    /// A reaction pops up.
    static var reaction: Animation {
        .spring(duration: 0.34, bounce: 0.38).disabledDuringTests()
    }
    
    /// The message field changes: the reply, the send button.
    static var composer: Animation {
        .spring(duration: 0.26, bounce: 0.1).disabledDuringTests()
    }
}
