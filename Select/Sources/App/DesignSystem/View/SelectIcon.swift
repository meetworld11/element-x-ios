//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A Phosphor Regular icon from `SelectIcons.xcassets`; the raw value is the official Phosphor name.
enum SelectIcon: String, CaseIterable {
    case archive
    case arrowRight = "arrow-right"
    case bell
    case bellSlash = "bell-slash"
    case caretLeft = "caret-left"
    case caretRight = "caret-right"
    case chatCircleText = "chat-circle-text"
    case chatsCircle = "chats-circle"
    case check
    case checks
    case house
    case houseLine = "house-line"
    case lock
    case magnifyingGlass = "magnifying-glass"
    case microphone
    case paperclip
    case plusCircle = "plus-circle"
    case pushPin = "push-pin"
    case squaresFour = "squares-four"
    case sun
    case videoCamera = "video-camera"
    case warningCircle = "warning-circle"
    
    var image: Image {
        Image("SelectIcons/\(rawValue)")
    }
}

/// A Select icon at 24 pt that scales with Dynamic Type, tinted with the foreground style.
struct SelectIconView: View {
    @ScaledMetric private var size: CGFloat
    
    let icon: SelectIcon
    
    init(_ icon: SelectIcon, size: CGFloat = 24, relativeTo textStyle: Font.TextStyle = .body) {
        self.icon = icon
        _size = ScaledMetric(wrappedValue: size, relativeTo: textStyle)
    }
    
    var body: some View {
        icon.image
            .resizable()
            .renderingMode(.template)
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
