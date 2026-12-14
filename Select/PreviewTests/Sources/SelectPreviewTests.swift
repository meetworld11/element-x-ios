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
    
    func assertSnapshots(matching preview: _Preview,
                         step: Int,
                         testName: String = #function,
                         sourceLocation: SourceLocation = #_sourceLocation) async throws {
        let preferences = SnapshotPreferences()
        
        let preferenceReadingView = preview.content
            .onPreferenceChange(SnapshotPrecisionPreferenceKey.self) { preferences.precision = $0 }
            .onPreferenceChange(SnapshotPerceptualPrecisionPreferenceKey.self) { preferences.perceptualPrecision = $0 }
            .onPreferenceChange(SnapshotFulfillmentPreferenceKey.self) { preferences.fulfillmentSource = $0?.source }
        
        // Rendering once triggers the preference updates. The renderer lives until the end of the test, as upstream:
        // released right away, it tears down appearance effects (onAppear, focus) outside an update and SwiftUI traps.
        let imageRenderer = ImageRenderer(content: preferenceReadingView)
        _ = imageRenderer.uiImage
        defer { withExtendedLifetime(imageRenderer) { } }
        
        switch preferences.fulfillmentSource {
        case .publisher(let publisher):
            try await deferFulfillment(publisher) { $0 == true }.fulfill()
        case .sequence(let sequence):
            try await deferFulfillment(sequence) { $0 == true }.fulfill()
        case .none:
            break
        }
        
        let suiteName = String(testName.dropLast(2))
        let isScreen = if case .device = preview.layout {
            true
        } else {
            false
        }
        let baseName = preview.displayName ?? "\(step)"
        
        for variant in variants {
            let traits = UITraitCollection { traits in
                traits.displayScale = 2.0
                traits.userInterfaceStyle = variant.style
                traits.preferredContentSizeCategory = variant.contentSize
            }
            
            let failure = withSnapshotTesting(record: recordMode) {
                verifySnapshot(of: isScreen ? preview.content : AnyView(preview.content.frame(width: ViewImageConfig.iPhoneX.size?.width).fixedSize(horizontal: false, vertical: true)),
                               as: .selectImage(precision: preferences.precision,
                                                perceptualPrecision: preferences.perceptualPrecision,
                                                isScreen: isScreen,
                                                traits: traits),
                               named: "\(baseName)-\(variant.name)-\(localeCode)",
                               testName: suiteName)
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

private extension Snapshotting where Value: SwiftUI.View, Format == UIImage {
    static func selectImage(precision: Float, perceptualPrecision: Float, isScreen: Bool, traits: UITraitCollection) -> Snapshotting {
        // The 1pt safe area stops SnapshotTesting from rendering the origin at (10000, 10000).
        let safeArea = UIEdgeInsets(top: 1, left: 1, bottom: 1, right: 1)
        let screenSize = ViewImageConfig.iPhoneX.size
        
        return SimplySnapshotting<UIImage>(pathExtension: "png",
                                           diffing: .image(precision: precision, perceptualPrecision: perceptualPrecision, scale: traits.displayScale))
            .asyncPullback { view in
                let hostingController = UIHostingController(rootView: view)
                var config = ViewImageConfig(safeArea: safeArea, size: screenSize, traits: traits)
                
                if !isScreen {
                    // iOS 27 applies the window's safe area when rendering, which sizeThatFits ignores, clipping the content.
                    hostingController.safeAreaRegions = []
                    config.size = hostingController.sizeThatFits(in: .zero)
                }
                
                return snapshotView(config: config,
                                    drawHierarchyInKeyWindow: false,
                                    traits: traits,
                                    view: hostingController.view,
                                    viewController: hostingController)
            }
    }
}
