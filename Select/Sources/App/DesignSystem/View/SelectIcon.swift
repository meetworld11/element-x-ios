//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A Phosphor Regular icon from `SelectIcons.xcassets`; the raw value is the official Phosphor name.
enum SelectIcon: String, CaseIterable {
    case addressBook = "address-book"
    case archive
    case arrowBendUpLeft = "arrow-bend-up-left"
    case arrowRight = "arrow-right"
    case arrowUp = "arrow-up"
    case bell
    case bellSlash = "bell-slash"
    case briefcase
    case camera
    case caretDown = "caret-down"
    case caretLeft = "caret-left"
    case caretRight = "caret-right"
    case chatCircleText = "chat-circle-text"
    case chatsCircle = "chats-circle"
    case check
    case checkCircle = "check-circle"
    case checks
    case clock
    case clockCounterClockwise = "clock-counter-clockwise"
    case copy
    case deviceMobile = "device-mobile"
    case downloadSimple = "download-simple"
    case eye
    case eyeSlash = "eye-slash"
    case fileText = "file-text"
    case flag
    case globe
    case handPalm = "hand-palm"
    case house
    case houseLine = "house-line"
    case info
    case key
    case lock
    case lockKey = "lock-key"
    case lockSimpleOpen = "lock-simple-open"
    case magnifyingGlass = "magnifying-glass"
    case microphone
    case minus
    case paperclip
    case pencilSimple = "pencil-simple"
    case photo = "image"
    case plus
    case plusCircle = "plus-circle"
    case prohibit
    case pushPin = "push-pin"
    case question
    case shieldCheck = "shield-check"
    case signOut = "sign-out"
    case slidersHorizontal = "sliders-horizontal"
    case squaresFour = "squares-four"
    case sun
    case userPlus = "user-plus"
    case usersThree = "users-three"
    case videoCamera = "video-camera"
    case warningCircle = "warning-circle"
    case whatsappLogo = "whatsapp-logo"
    case x
    
    var image: Image {
        Image("SelectIcons/\(rawValue)")
    }
    
    /// Arrows and carets point the other way in right-to-left layouts.
    var isDirectional: Bool {
        switch self {
        case .arrowBendUpLeft, .arrowRight, .caretLeft, .caretRight: true
        default: false
        }
    }
}

/// A Select icon at 24 pt that scales with Dynamic Type, tinted with the foreground style.
///
/// Decorative unless it has an accessibility label, e.g. a status icon such as pinned or read.
struct SelectIconView: View {
    @ScaledMetric private var size: CGFloat
    
    let icon: SelectIcon
    let accessibilityLabel: String?
    
    init(_ icon: SelectIcon, size: CGFloat = 24, relativeTo textStyle: Font.TextStyle = .body, accessibilityLabel: String? = nil) {
        self.icon = icon
        self.accessibilityLabel = accessibilityLabel
        _size = ScaledMetric(wrappedValue: size, relativeTo: textStyle)
    }
    
    var body: some View {
        icon.image
            .resizable()
            .renderingMode(.template)
            .scaledToFit()
            .frame(width: size, height: size)
            .flipsForRightToLeftLayoutDirection(icon.isDirectional)
            .accessibilityLabel(accessibilityLabel ?? "")
            .accessibilityHidden(accessibilityLabel == nil)
    }
}
