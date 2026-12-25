//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The cover of a group from edge to edge under the status bar, with the name and a line about the group over it.
///
/// Put it first in a scroll view that ignores the top safe area.
struct SelectGroupHero: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let name: String
    let details: String
    let coverURL: URL?
    let mediaProvider: MediaProviderProtocol?
    
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            SelectRemoteImage(url: coverURL, name: name, mediaProvider: mediaProvider, width: nil, height: 340, cornerRadius: 0)
                .overlay {
                    // For the status bar and the name, on any photo.
                    LinearGradient(stops: [.init(color: .select.overlayImage.opacity(0.3), location: 0),
                                           .init(color: .select.overlayImage.opacity(0), location: 0.3),
                                           .init(color: .select.overlayImage.opacity(0), location: 0.4),
                                           .init(color: .select.overlayImage.opacity(0.75), location: 1)],
                                   startPoint: .top,
                                   endPoint: .bottom)
                }
            VStack(alignment: .leading, spacing: Spacing.s2) {
                Text(name)
                    .font(.select.titleScreen)
                    .accessibilityAddTraits(.isHeader)
                Text(details)
                    .font(.select.bodySecondary)
            }
            .foregroundStyle(.select.textOnImage)
            .lineLimit(dynamicTypeSize.isAccessibilitySize ? 3 : 2)
            .padding(.horizontal, Spacing.s20)
            .padding(.bottom, Spacing.s16)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Previews

struct SelectGroupHero_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            SelectGroupHero(name: "Ужины в центре", details: "Москва · 128 участников", coverURL: .mockMXCImage, mediaProvider: MediaProviderMock(.init()))
            SelectGroupHero(name: "Ужины в центре", details: "Москва · 128 участников", coverURL: nil, mediaProvider: nil)
        }
        .frame(width: 402)
        .previewLayout(.sizeThatFits)
    }
}
