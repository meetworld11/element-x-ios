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
                        context.send(viewAction: .mediaTapped(itemID: media.itemID))
                    }
            }
            
            if let caption = media.caption {
                SelectMessageBody(text: caption)
                    .padding(.horizontal, Spacing.s8)
            }
        }
    }
    
    private var picture: some View {
        // The bubble leaves the media 6 pt on each side.
        let maxWidth = SelectBubbleLayout.maxWidth(isDM: context.viewState.isDM, isOutgoing: isOutgoing) - 2 * Spacing.s6
        let size = SelectBubbleLayout.mediaSize(of: media.preview?.size, maxWidth: maxWidth)
        return Color.select.bgInput
            .overlay { image }
            .overlay {
                if media.isSending {
                    SelectMediaBadge {
                        ProgressView()
                            .tint(.select.accent)
                    }
                    .accessibilityHidden(true) // The clock by the time says it.
                }
            }
            .frame(width: size.width, height: size.height)
            .clipShape(RoundedRectangle(cornerRadius: Radius.inputCompact, style: .continuous))
            .contentShape(Rectangle())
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
                    .foregroundStyle(.select.textPrimary)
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
            .overlay {
                Circle()
                    .strokeBorder(.select.borderDivider, lineWidth: 4)
            }
            .padding(Spacing.s4)
            .background(Color.select.bgCard.opacity(0.9), in: Circle())
            .selectShadow(SelectShadow.small)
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
