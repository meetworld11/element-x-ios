//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import AVKit
import Kingfisher
import SwiftUI

/// Replaces the upstream `MediaUploadPreviewScreen` (Figma «Предпросмотр фото» 1:6495): the picked files, their caption and sending.
///
/// Upstream's cropping and drawing aren't in the frame.
struct SelectMediaUploadPreviewScreen: View {
    @Environment(\.displayScale) private var displayScale
    @Bindable var context: MediaUploadPreviewScreenViewModel.Context
    @State private var model: SelectMediaUploadPreviewModel
    @State private var isAboveHomeIndicator = true
    
    /// Previews set `model`.
    init(context: MediaUploadPreviewScreenViewModel.Context, model: SelectMediaUploadPreviewModel? = nil) {
        self.context = context
        _model = State(initialValue: model ?? SelectMediaUploadPreviewModel(urls: context.viewState.mediaURLs))
    }
    
    var body: some View {
        pages
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.select.overlayImage)
            .safeAreaInset(edge: .top, spacing: 0) { header }
            .safeAreaInset(edge: .bottom, spacing: 0) { bottomBar }
            // As in Photos: pictures look better on black in both themes.
            .environment(\.colorScheme, .dark)
            .preferredColorScheme(.dark)
            .disabled(context.viewState.shouldDisableInteraction)
            .interactiveDismissDisabled()
            .alert(item: $context.alertInfo)
            .task { await model.loadPictures(scale: displayScale) }
    }
    
    private var header: some View {
        ZStack {
            if model.files.count > 1 {
                Text(SL10n.screenSelectUploadPosition(model.selectedID + 1, model.files.count))
                    .font(.select.bodyEmphasis)
                    .foregroundStyle(.select.textOnImage)
                    .accessibilityHidden(true) // The thumbnails say it.
            }
            Button(action: cancel) {
                SelectIconView(.x, size: 22)
                    .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                    .foregroundStyle(.select.textOnImage)
                    .frame(width: 44, height: 44)
                    .contentShape(Circle())
                    .selectGlass(in: Circle(), isInteractive: true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(SL10n.actionSelectCancel)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s8)
    }
    
    // MARK: Files
    
    @ViewBuilder
    private var pages: some View {
        if model.files.count == 1, let file = model.files.first {
            page(file)
        } else {
            TabView(selection: $model.selectedID) {
                ForEach(model.files) { file in
                    Tab(value: file.id) {
                        page(file)
                    }
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
        }
    }
    
    @ViewBuilder
    private func page(_ file: SelectMediaUploadPreviewModel.File) -> some View {
        if file.kind == .video {
            SelectVideoPage(url: file.url)
        } else if let picture = model.pictures[file.id] {
            VStack(spacing: Spacing.s12) {
                Group {
                    if file.isGIF {
                        KFAnimatedImage(source: .provider(LocalFileImageDataProvider(fileURL: file.url)))
                            .aspectRatio(picture.size, contentMode: .fit)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        SelectZoomablePicture(picture: picture)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(file.kindTitle)
                .accessibilityAddTraits(.isImage)
                if file.kind == .document {
                    filename(of: file)
                }
            }
        } else if model.isLoading {
            ProgressView()
                .tint(.select.accent)
        } else {
            VStack(spacing: Spacing.s12) {
                SelectIconView(.fileText, size: 64)
                    .foregroundStyle(.select.accent)
                filename(of: file)
            }
        }
    }
    
    private func filename(of file: SelectMediaUploadPreviewModel.File) -> some View {
        Text(file.url.lastPathComponent)
            .font(.select.bodySecondaryMedium)
            .foregroundStyle(.select.textPrimary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, Spacing.s16)
            .padding(.bottom, Spacing.s12)
    }
    
    /// The files to switch between, the one on show in a ring.
    private var strip: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Spacing.s8) {
                ForEach(model.files) { file in
                    thumbnail(of: file)
                }
            }
            // The ring is outside of the picture.
            .padding(.horizontal, Spacing.s12)
            .padding(.vertical, Spacing.s4)
        }
        .scrollIndicators(.hidden)
    }
    
    private func thumbnail(of file: SelectMediaUploadPreviewModel.File) -> some View {
        let isSelected = file.id == model.selectedID
        return Button {
            withElementAnimation { model.selectedID = file.id }
        } label: {
            Color.select.bgInput
                .overlay {
                    if let picture = model.pictures[file.id] {
                        Image(uiImage: picture)
                            .resizable()
                            .scaledToFill()
                    } else {
                        SelectIconView(.fileText)
                            .dynamicTypeSize(...DynamicTypeSize.large)
                            .foregroundStyle(.select.accent)
                    }
                }
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: Radius.inputCompact, style: .continuous))
                .opacity(isSelected ? 1 : 0.7)
                .overlay {
                    if isSelected {
                        RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                            .strokeBorder(.select.accent, lineWidth: 4)
                            .padding(-Spacing.s4)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(SL10n.a11ySelectUploadFile(file.kindTitle, file.id + 1, model.files.count))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
    
    // MARK: Caption
    
    private var bottomBar: some View {
        VStack(spacing: Spacing.s8) {
            if model.files.count > 1 {
                strip
            }
            HStack(alignment: .bottom, spacing: Spacing.s4) {
                SelectUploadCaptionField(context: context, onSend: send, onCancel: cancel)
                SelectComposerButton(kind: .send, action: send)
                    .padding(Spacing.s4)
            }
            .selectGlass(in: RoundedRectangle(cornerRadius: Radius.input, style: .continuous))
            .padding(.horizontal, Spacing.s12)
        }
        .padding(.top, Spacing.s8)
        .padding(.bottom, isAboveHomeIndicator ? 0 : Spacing.s8)
        .selectComposerBar(background: .select.overlayImage)
        .selectReadHomeIndicator($isAboveHomeIndicator)
    }
    
    func send() {
        context.send(viewAction: .send)
    }
    
    func cancel() {
        context.send(viewAction: .cancel)
    }
}

/// A view of its own for the text size: the screen can keep the one it was created with.
private struct SelectUploadCaptionField: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Bindable var context: MediaUploadPreviewScreenViewModel.Context
    let onSend: () -> Void
    let onCancel: () -> Void
    @FocusState private var isCaptionFocused: Bool
    
    var body: some View {
        // The placeholder of the field has one line.
        MessageComposerTextField(placeholder: dynamicTypeSize.isAccessibilitySize ? SL10n.screenSelectUploadCaptionShort : SL10n.screenSelectUploadCaption,
                                 text: $context.caption,
                                 presendCallback: $context.presendCallback,
                                 selectedRange: $context.selectedRange,
                                 maxHeight: ComposerConstant.maxHeight,
                                 keyHandler: handleKeyPress) { _ in }
            .tint(.select.accent)
            .focused($isCaptionFocused)
            .padding(.leading, Spacing.s16)
            .padding(.vertical, Spacing.s8)
            .frame(minHeight: 46)
            .contentShape(Rectangle())
            // The text is shorter than the field.
            .onTapGesture { isCaptionFocused = true }
    }
    
    private func handleKeyPress(_ key: UIKeyboardHIDUsage) {
        switch key {
        case .keyboardReturnOrEnter: onSend()
        case .keyboardEscape: onCancel()
        default: break
        }
    }
}

/// A picture that fits its place and grows with a pinch or a double tap, as in upstream's Quick Look.
private struct SelectZoomablePicture: UIViewRepresentable {
    let picture: UIImage
    
    func makeUIView(context: Context) -> SelectZoomView {
        SelectZoomView(picture: picture)
    }
    
    func updateUIView(_ view: SelectZoomView, context: Context) {
        view.imageView.image = picture
    }
}

private final class SelectZoomView: UIScrollView, UIScrollViewDelegate {
    let imageView: UIImageView
    private var fittedSize = CGSize.zero
    
    init(picture: UIImage) {
        imageView = UIImageView(image: picture)
        super.init(frame: .zero)
        
        imageView.contentMode = .scaleAspectFit
        addSubview(imageView)
        delegate = self
        maximumZoomScale = 4
        showsHorizontalScrollIndicator = false
        showsVerticalScrollIndicator = false
        contentInsetAdjustmentBehavior = .never
        
        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(toggleZoom))
        doubleTap.numberOfTapsRequired = 2
        addGestureRecognizer(doubleTap)
    }
    
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not available.")
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        // It scrolls by laying out too, so only for a new size, e.g. with the keyboard.
        guard bounds.size != fittedSize else { return }
        fittedSize = bounds.size
        zoomScale = 1
        imageView.frame = CGRect(origin: .zero, size: fittedSize)
        contentSize = fittedSize
    }
    
    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        imageView
    }
    
    @objc private func toggleZoom(_ gesture: UITapGestureRecognizer) {
        guard zoomScale == 1 else {
            setZoomScale(1, animated: true)
            return
        }
        let point = gesture.location(in: imageView)
        let size = CGSize(width: bounds.width / 2, height: bounds.height / 2)
        zoom(to: CGRect(origin: CGPoint(x: point.x - size.width / 2, y: point.y - size.height / 2), size: size), animated: true)
    }
}

private struct SelectVideoPage: View {
    @State private var player: AVPlayer?
    let url: URL
    
    var body: some View {
        VideoPlayer(player: player)
            .task {
                // Again when the page comes back: the player stays.
                if player == nil {
                    player = AVPlayer(url: url)
                }
            }
            .onDisappear { player?.pause() }
    }
}

// MARK: - Previews

struct SelectMediaUploadPreview_Previews: PreviewProvider, TestablePreview {
    static let photoURLs = ["preview_image", "preview_video"].compactMap { Bundle.main.url(forResource: $0, withExtension: "jpg") }
    static let photos = makeViewModel(photoURLs)
    static let photo = makeViewModel(Array(photoURLs.prefix(1)), caption: "Ужин в 21:00, центр")
    
    static var previews: some View {
        screen(photos)
        
        screen(photo)
            .previewDisplayName("One photo")
    }
    
    static func screen(_ viewModel: MediaUploadPreviewScreenViewModel) -> some View {
        let urls = viewModel.context.viewState.mediaURLs
        // Loaded at once: a snapshot doesn't wait for Quick Look.
        let pictures = urls.enumerated().compactMap { index, url in UIImage(contentsOfFile: url.path).map { (index, $0) } }
        return SelectMediaUploadPreviewScreen(context: viewModel.context,
                                              model: SelectMediaUploadPreviewModel(urls: urls, pictures: Dictionary(uniqueKeysWithValues: pictures)))
    }
    
    static func makeViewModel(_ urls: [URL], caption: String? = nil) -> MediaUploadPreviewScreenViewModel {
        MediaUploadPreviewScreenViewModel(mediaURLs: urls,
                                          caption: caption.map(NSAttributedString.init(string:)),
                                          title: nil,
                                          shouldShowCaptionWarning: true,
                                          galleryEnabled: false,
                                          mediaUploadingPreprocessor: MediaUploadingPreprocessor(userSettings: .mock()),
                                          mediaSenders: [TimelineControllerMock(.init())],
                                          clientProxy: ClientProxyMock(.init()),
                                          userIndicatorController: UserIndicatorControllerMock())
    }
}
