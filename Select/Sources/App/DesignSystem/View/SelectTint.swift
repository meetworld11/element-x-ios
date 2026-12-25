//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The colours of the icon tiles and of the avatars without a photo.
enum SelectTint: CaseIterable {
    case orange
    case blue
    case purple
    case green
    case pink
    case teal
    case olive
    case grey
    
    /// Behind a white icon.
    var color: Color {
        switch self {
        case .orange: .select.tintOrange
        case .blue: .select.tintBlue
        case .purple: .select.tintPurple
        case .green: .select.tintGreen
        case .pink: .select.tintPink
        case .teal: .select.tintTeal
        case .olive: .select.tintOlive
        case .grey: .select.tintGrey
        }
    }
    
    /// Behind initials.
    var subtle: Color {
        switch self {
        case .orange: .select.tintOrangeSubtle
        case .blue: .select.tintBlueSubtle
        case .purple: .select.tintPurpleSubtle
        case .green: .select.tintGreenSubtle
        case .pink: .select.tintPinkSubtle
        case .teal: .select.tintTealSubtle
        case .olive: .select.tintOliveSubtle
        case .grey: .select.tintGreySubtle
        }
    }
    
    /// The initials.
    var text: Color {
        switch self {
        case .orange: .select.tintOrangeText
        case .blue: .select.tintBlueText
        case .purple: .select.tintPurpleText
        case .green: .select.tintGreenText
        case .pink: .select.tintPinkText
        case .teal: .select.tintTealText
        case .olive: .select.tintOliveText
        case .grey: .select.tintGreyText
        }
    }
    
    /// The same colour for the same name on every launch and device.
    static func of(_ name: String) -> SelectTint {
        // Not `hashValue`, which is seeded at random.
        let hash = name.unicodeScalars.reduce(UInt32(0)) { $0 &* 31 &+ $1.value }
        let tints = allCases.filter { $0 != .grey }
        return tints[Int(hash % UInt32(tints.count))]
    }
}

/// A white icon on a coloured rounded square, as in the system settings; it grows with the text.
struct SelectIconTile: View {
    @ScaledMetric private var size: CGFloat
    
    private let icon: SelectIcon
    private let tint: SelectTint
    private let baseSize: CGFloat
    
    init(_ icon: SelectIcon, tint: SelectTint, size: CGFloat = 30) {
        self.icon = icon
        self.tint = tint
        baseSize = size
        _size = ScaledMetric(wrappedValue: size, relativeTo: .largeTitle)
    }
    
    var body: some View {
        SelectIconView(icon, size: baseSize * 0.6, relativeTo: .largeTitle)
            .foregroundStyle(.select.textOnImage)
            .frame(width: size, height: size)
            .background(tint.color, in: RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
            .accessibilityHidden(true)
    }
}

extension View {
    /// Liquid Glass behind floating controls; a material before iOS 26. Glass isn't drawn in snapshots, they get a plain fill.
    @ViewBuilder
    func selectGlass(in shape: some Shape = Capsule(style: .circular), isInteractive: Bool = false) -> some View {
        if ProcessInfo.isRunningUnitTests {
            background(.select.bgCard, in: shape)
        } else if #available(iOS 26.0, *) {
            glassEffect(isInteractive ? .regular.interactive() : .regular, in: shape)
        } else {
            background(.regularMaterial, in: shape)
        }
    }
    
    /// The system question before a dangerous action, with «Отмена».
    func selectConfirmation(_ title: String,
                            isPresented: Binding<Bool>,
                            message: String? = nil,
                            actionTitle: String,
                            actionIdentifier: String = "",
                            action: @escaping () -> Void) -> some View {
        alert(title, isPresented: isPresented) {
            Button(actionTitle, role: .destructive, action: action)
                .accessibilityIdentifier(actionIdentifier)
            Button(SL10n.actionSelectCancel, role: .cancel) { }
        } message: {
            if let message {
                Text(message)
            }
        }
    }
}

// MARK: - Previews

struct SelectTint_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        HStack(spacing: Spacing.s8) {
            ForEach(SelectTint.allCases, id: \.self) { tint in
                VStack(spacing: Spacing.s8) {
                    SelectIconTile(.bell, tint: tint)
                    Text("АС")
                        .font(.select.captionEmphasis)
                        .foregroundStyle(tint.text)
                        .padding(Spacing.s8)
                        .background(tint.subtle, in: Circle())
                }
            }
        }
        .padding(Spacing.s16)
        .background(Color.select.bgCard)
        .previewLayout(.sizeThatFits)
    }
}
