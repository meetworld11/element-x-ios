//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The bubble's content for a photo or a video (Figma «Личный чат: фото и видео» 1:6555): a tap opens it.
///
/// Loading, the hidden media setting and the content scanner are upstream's.
struct SelectMediaContent: View {
    @EnvironmentObject private var context: TimelineViewModel.Context
    @Environment(\.shouldAutomaticallyLoadImages) private var loadsAutomatically
    @State private var isRevealed = false
    let media: SelectMedia
    let isOutgoing: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s6) {
            SelectScannedMedia(source: media.source, thumbnailSource: media.preview?.source) {
                picture
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(media.isVideo ? SL10n.screenSelectReplyVideo : SL10n.screenSelectReplyPhoto)
                    .accessibilityAddTraits(.isButton)
                    .onTapGesture {
                        if isHidden {
                            withSelectAnimation { isRevealed = true }
                        } else {
                            context.send(viewAction: .mediaTapped(itemID: media.itemID))
                        }
                    }
            }
            
            if let caption = media.caption {
                SelectMessageBody(text: caption)
                    .padding(.horizontal, Spacing.s14)
                    // No wider than the photo, which would leave a gap beside it.
                    .frame(maxWidth: size.width, alignment: .leading)
            }
        }
    }
    
    /// With a text below, the photo takes the whole width of the bubble.
    private var size: CGSize {
        let maxWidth = SelectBubbleLayout.maxWidth(isDM: context.viewState.isDM, isOutgoing: isOutgoing)
        let size = SelectBubbleLayout.mediaSize(of: media.preview?.size, maxWidth: maxWidth)
        guard media.caption != nil else { return size }
        return CGSize(width: maxWidth, height: min(size.height * maxWidth / size.width, SelectBubbleLayout.maxMediaHeight).rounded())
    }
    
    private var picture: some View {
        Color.select.bgInput
            .overlay {
                if isHidden {
                    hiddenImage
                } else {
                    image
                        .environment(\.shouldAutomaticallyLoadImages, true)
                }
            }
            .overlay {
                if media.isSending {
                    SelectMediaBadge {
                        ProgressView()
                            .tint(.select.textOnImage)
                    }
                    .accessibilityHidden(true) // The clock by the time says it.
                }
            }
            .frame(width: size.width, height: size.height)
            .clipped()
            .contentShape(Rectangle())
    }
    
    private var isHidden: Bool {
        !loadsAutomatically && !isRevealed && media.preview != nil
    }
    
    private var hiddenImage: some View {
        // As dark as a hidden album: the button's white text is over it.
        Color.select.tintGrey
            .overlay {
                // A small image, so that it's fast.
                if let blurhash = media.blurhash, let image = UIImage(blurHash: blurhash, size: CGSize(width: 10, height: 10)) {
                    Image(uiImage: image)
                        .resizable()
                }
            }
            .overlay {
                SelectShowMediaButton {
                    withSelectAnimation { isRevealed = true }
                }
            }
    }
    
    @ViewBuilder
    private var image: some View {
        if let preview = media.preview {
            LoadableImage(mediaSource: preview.source,
                          mediaType: .timelineItem(uniqueID: media.itemID.uniqueID),
                          blurhash: media.blurhash,
                          size: preview.size,
                          mediaProvider: context.mediaProvider) { image in
                image
                    .scaledToFill()
                    .overlay { playIcon }
            } placeholder: {
                Color.select.bgInput
            }
        } else {
            playIcon
        }
    }
    
    @ViewBuilder
    private var playIcon: some View {
        if media.isVideo, !media.isSending {
            SelectMediaBadge {
                Image(systemName: "play.fill")
                    .font(.select.titleSection)
                    .foregroundStyle(.select.textOnImage)
            }
        }
    }
}

/// The circle over a video: the play mark, or the ring while it's being sent.
private struct SelectMediaBadge<Content: View>: View {
    @ViewBuilder let content: Content
    
    var body: some View {
        content
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .frame(width: 56, height: 56)
            .background(Color.select.overlayImage.opacity(0.5), in: Circle())
    }
}

/// «Показать» over the media that the user's settings hide.
struct SelectShowMediaButton: View {
    let action: () -> Void
    
    var body: some View {
        HStack(spacing: Spacing.s6) {
            SelectIconView(.eye, size: 18, relativeTo: .subheadline)
            Text(SL10n.actionSelectShow)
                .font(.select.bodySecondaryEmphasis)
        }
        .foregroundStyle(.select.textOnImage)
        .padding(.horizontal, Spacing.s16)
        .frame(minHeight: 40)
        .background(Color.select.overlayImage.opacity(0.5), in: Capsule(style: .circular))
        .contentShape(Rectangle())
        // A real button fires together with the long press of the message menu.
        .onTapGesture(perform: action)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(.default, action)
    }
}

/// Shows media once the content scanner lets it through, where the server has one.
struct SelectScannedMedia<Content: View>: View {
    @EnvironmentObject private var context: TimelineViewModel.Context
    let source: MediaSourceProxy?
    var thumbnailSource: MediaSourceProxy?
    @ViewBuilder let content: () -> Content
    
    var body: some View {
        ContentScanningView(contentScannerService: context.contentScannerService,
                            mediaSource: source,
                            thumbnailSource: thumbnailSource) {
            content()
        } scanningContent: {
            ProgressView()
                .frame(minWidth: SelectBubbleLayout.minMediaSide, minHeight: 44)
        } unsafeContent: { failure in
            ContentScanningFailureView(failure: failure)
                .padding(Spacing.s8)
        }
    }
}
