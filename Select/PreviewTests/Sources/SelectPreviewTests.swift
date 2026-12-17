//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
@testable import SnapshotTesting
import SwiftUI
import Testing

/// Snapshot harness for Select previews: iPhone in light, dark and an accessibility text size.
///
/// A screen is drawn at the size of the Figma frames, 402 × 874. A preview of a taller frame asks for its height with
/// `.previewLayout(.fixed(width: 402, height: …))`. Components (`.sizeThatFits`) take their own height.
///
/// A trimmed copy of the upstream `PreviewTests` helpers. It has to live in `Select/`, because SnapshotTesting
/// stores references next to the file that calls `verifySnapshot`, and the upstream helper would write ours
/// into `PreviewTests/Sources/__Snapshots__`.
struct SelectPreviewTests {
    private let simulatorDevice = "iPhone14,6" // iPhone SE (3rd generation)
    private let requiredOSVersion = (major: 27, minor: 2)
    private let variants: [SnapshotVariant] = [.init(name: "light", style: .light, contentSize: .large),
                                               .init(name: "dark", style: .dark, contentSize: .large),
                                               .init(name: "a11y", style: .light, contentSize: .accessibilityExtraLarge)]
    /// A missing reference fails the test unless `test.sh --record` sets `RECORD_FAILURES`.
    private let recordMode: SnapshotTestingConfiguration.Record
    
    init() {
        recordMode = ProcessInfo.processInfo.environment["RECORD_FAILURES"] == "true" ? .failed : .never
        checkEnvironment()
        UIView.setAnimationsEnabled(false)
        // The test host never calls setUp(), so the snapshots apply the theme themselves.
        SelectTheme.apply()
    }
    
    /// `previews` is evaluated for every variant of a screen: a navigation stack hosted again keeps the traits of the first time.
    func assertSnapshots(matching previews: () -> [_Preview],
                         step: Int,
                         testName: String = #function,
                         sourceLocation: SourceLocation = #_sourceLocation) async throws {
        let preview = previews()[step]
        let preferences = SnapshotPreferences()
        
        let preferenceReadingView = preview.content
            .onPreferenceChange(SnapshotPrecisionPreferenceKey.self) { preferences.precision = $0 }
            .onPreferenceChange(SnapshotPerceptualPrecisionPreferenceKey.self) { preferences.perceptualPrecision = $0 }
            .onPreferenceChange(SnapshotFulfillmentPreferenceKey.self) { preferences.fulfillmentSource = $0?.source }
        
        // Rendering once triggers the preference updates. The renderer is emptied by another rendering before it goes: released
        // with the screen in it, it tears down appearance effects (onAppear, focus) outside an update and SwiftUI traps.
        let imageRenderer = ImageRenderer(content: AnyView(preferenceReadingView))
        _ = imageRenderer.uiImage
        defer {
            imageRenderer.content = AnyView(EmptyView())
            _ = imageRenderer.uiImage
        }
        
        switch preferences.fulfillmentSource {
        case .publisher(let publisher):
            try await deferFulfillment(publisher) { $0 == true }.fulfill()
        case .sequence(let sequence):
            try await deferFulfillment(sequence) { $0 == true }.fulfill()
        case .none:
            break
        }
        
        let suiteName = String(testName.dropLast(2))
        let screenSize: CGSize? = switch preview.layout {
        case .device: .figmaFrame
        case .fixed(let width, let height): CGSize(width: width, height: height)
        default: nil
        }
        let baseName = preview.displayName ?? "\(step)"
        var windows: [ScreenWindow] = []
        defer { windows.forEach { $0.close() } }
        
        for variant in variants {
            let traits = UITraitCollection { traits in
                traits.displayScale = 2.0
                traits.userInterfaceStyle = variant.style
                traits.preferredContentSizeCategory = variant.contentSize
            }
            let name = "\(baseName)-\(variant.name)-\(localeCode)"
            
            let window = screenSize.map { ScreenWindow(content: previews()[step].content, size: $0, traits: traits) }
            if let window {
                windows.append(window)
            }
            
            let failure = withSnapshotTesting(record: recordMode) {
                if let window {
                    verifySnapshot(of: window.image(format: .init(for: traits)),
                                   as: .image(precision: preferences.precision, perceptualPrecision: preferences.perceptualPrecision, scale: traits.displayScale),
                                   named: name,
                                   testName: suiteName)
                } else {
                    verifySnapshot(of: preview.content.frame(width: CGSize.figmaFrame.width).fixedSize(horizontal: false, vertical: true),
                                   as: .componentImage(precision: preferences.precision, perceptualPrecision: preferences.perceptualPrecision, traits: traits),
                                   named: name,
                                   testName: suiteName)
                }
            }
            
            if let failure {
                Issue.record(Comment(rawValue: failure), sourceLocation: sourceLocation)
            }
        }
    }
    
    // MARK: - Private
    
    private var localeCode: String {
        let language = Locale.current.language
        return "\(language.languageCode?.identifier ?? "")-\(language.region?.identifier ?? "")"
    }
    
    private func checkEnvironment() {
        let deviceModel = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"]
        guard deviceModel?.contains(simulatorDevice) ?? false else {
            fatalError("\(deviceModel ?? "Unknown") is the wrong simulator. Use iPhone SE (3rd generation) for these tests.")
        }
        
        let osVersion = ProcessInfo.processInfo.operatingSystemVersion
        guard osVersion.majorVersion == requiredOSVersion.major, osVersion.minorVersion == requiredOSVersion.minor else {
            fatalError("Switch to iOS \(requiredOSVersion.major).\(requiredOSVersion.minor) for these tests.")
        }
    }
}

private struct SnapshotVariant {
    let name: String
    let style: UIUserInterfaceStyle
    let contentSize: UIContentSizeCategory
}

private final class SnapshotPreferences {
    var precision: Float = 1
    var perceptualPrecision: Float = 1
    var fulfillmentSource: SnapshotFulfillmentPreferenceKey.Source?
}

private extension CGSize {
    static let figmaFrame = CGSize(width: 402, height: 874)
}

/// The window a screen is drawn in: its size and safe area don't depend on the simulator.
private final class ScreenWindow: UIWindow {
    /// What the Figma frames leave for the status bar and the home indicator.
    override var safeAreaInsets: UIEdgeInsets {
        .init(top: 56, left: 0, bottom: 32, right: 0)
    }
    
    init(content: some SwiftUI.View, size: CGSize, traits: UITraitCollection) {
        super.init(frame: CGRect(origin: .zero, size: size))
        // Without a scene a navigation stack never hides its bar and leaves a gap for the large title.
        windowScene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        traitOverrides.displayScale = traits.displayScale
        traitOverrides.userInterfaceStyle = traits.userInterfaceStyle
        traitOverrides.preferredContentSizeCategory = traits.preferredContentSizeCategory
        // The text size is in the environment too: the traits arrive after the first pass, and a view that has read the size in it doesn't follow.
        rootViewController = UIHostingController(rootView: content.environment(\.dynamicTypeSize, DynamicTypeSize(traits.preferredContentSizeCategory) ?? .large))
        isHidden = false
    }
    
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func image(format: UIGraphicsImageRendererFormat) -> UIImage {
        layoutIfNeeded()
        // A navigation bar is laid out for a large title first, over the content, and gets its size in the next pass.
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1))
        layoutIfNeeded()
        return UIGraphicsImageRenderer(bounds: bounds, format: format).image { context in
            layer.render(in: context.cgContext)
        }
    }
    
    func close() {
        isHidden = true
        rootViewController = nil
    }
}

private extension Snapshotting where Value: SwiftUI.View, Format == UIImage {
    static func componentImage(precision: Float, perceptualPrecision: Float, traits: UITraitCollection) -> Snapshotting {
        SimplySnapshotting<UIImage>(pathExtension: "png",
                                    diffing: .image(precision: precision, perceptualPrecision: perceptualPrecision, scale: traits.displayScale))
            .asyncPullback { view in
                // The text size is in the environment too: the size is measured outside a window, without the traits.
                let hostingController = UIHostingController(rootView: view.environment(\.dynamicTypeSize, DynamicTypeSize(traits.preferredContentSizeCategory) ?? .large))
                // iOS 27 applies the window's safe area when rendering, which sizeThatFits ignores, clipping the content.
                hostingController.safeAreaRegions = []
                // The 1pt safe area stops SnapshotTesting from rendering the origin at (10000, 10000).
                let config = ViewImageConfig(safeArea: UIEdgeInsets(top: 1, left: 1, bottom: 1, right: 1),
                                             size: hostingController.sizeThatFits(in: .zero),
                                             traits: traits)
                return snapshotView(config: config,
                                    drawHierarchyInKeyWindow: false,
                                    traits: traits,
                                    view: hostingController.view,
                                    viewController: hostingController)
            }
    }
}
