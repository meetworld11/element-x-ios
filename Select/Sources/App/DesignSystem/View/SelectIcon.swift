//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A Phosphor icon from `SelectIcons.xcassets`; the raw value is the official Phosphor name. Regular, unless the name ends with another weight.
enum SelectIcon: String, CaseIterable {
    case addressBook = "address-book"
    case arrowBendUpLeft = "arrow-bend-up-left"
    case arrowRight = "arrow-right"
    case arrowUpBold = "arrow-up-bold"
    case bell
    case bellRinging = "bell-ringing"
    case bellSlash = "bell-slash"
    case briefcase
    case camera
    case cameraFill = "camera-fill"
    case caretDown = "caret-down"
    case caretLeft = "caret-left"
    case caretRight = "caret-right"
    case chatCircleText = "chat-circle-text"
    case chatCircleTextFill = "chat-circle-text-fill"
    case chatsCircle = "chats-circle"
    case chatsCircleFill = "chats-circle-fill"
    case check
    case checkBold = "check-bold"
    case checkCircle = "check-circle"
    case checksBold = "checks-bold"
    case clock
    case clockCounterClockwise = "clock-counter-clockwise"
    case copy
    case deviceMobile = "device-mobile"
    case downloadSimple = "download-simple"
    case eye
    case eyeSlash = "eye-slash"
    case filePDFFill = "file-pdf-fill"
    case fileText = "file-text"
    case flag
    case gearSix = "gear-six"
    case gearSixFill = "gear-six-fill"
    case globe
    case globeHemisphereWest = "globe-hemisphere-west"
    case handPalm = "hand-palm"
    case house
    case houseLine = "house-line"
    case houseLineFill = "house-line-fill"
    case info
    case key
    case lock
    case lockSimple = "lock-simple"
    case lockSimpleFill = "lock-simple-fill"
    case lockSimpleOpen = "lock-simple-open"
    case magnifyingGlass = "magnifying-glass"
    case microphoneFill = "microphone-fill"
    case minus
    case paperclip
    case paperPlaneRightFill = "paper-plane-right-fill"
    case paperPlaneTiltFill = "paper-plane-tilt-fill"
    case pencilSimple = "pencil-simple"
    case pencilSimpleFill = "pencil-simple-fill"
    case photo = "image"
    case photoSquare = "image-square"
    case plus
    case plusCircle = "plus-circle"
    case prohibit
    case pushPinFill = "push-pin-fill"
    case question
    case shieldCheck = "shield-check"
    case signOut = "sign-out"
    case slidersHorizontal = "sliders-horizontal"
    case squaresFour = "squares-four"
    case squaresFourFill = "squares-four-fill"
    case storefront
    case storefrontFill = "storefront-fill"
    case userPlus = "user-plus"
    case usersThree = "users-three"
    case videoCamera = "video-camera"
    case warning
    case warningCircle = "warning-circle"
    case warningCircleFill = "warning-circle-fill"
    case whatsappLogo = "whatsapp-logo"
    case x
    
    var image: Image {
        Image("SelectIcons/\(rawValue)")
    }
    
    /// The icon drawn at `size` points, a template for the tint. A tab bar shows an image at its own size, 256 pt for a Phosphor SVG.
    func uiImage(size: CGFloat) -> UIImage? {
        guard let icon = UIImage(named: "SelectIcons/\(rawValue)") else { return nil }
        let bounds = CGRect(origin: .zero, size: CGSize(width: size, height: size))
        return UIGraphicsImageRenderer(bounds: bounds).image { _ in icon.draw(in: bounds) }.withRenderingMode(.alwaysTemplate)
    }
    
    /// Arrows and carets point the other way in right-to-left layouts.
    var isDirectional: Bool {
        switch self {
        case .arrowBendUpLeft, .arrowRight, .caretLeft, .caretRight, .paperPlaneRightFill: true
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
            .accessibilityHidden(true, isEnabled: accessibilityLabel == nil)
    }
}
