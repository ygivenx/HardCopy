//
//  TestMode.swift
//  HardCopy
//

import UIKit

/// Launch arguments for UI tests. The simulator has no camera, so tests scan a
/// bundled image instead. Every option is off in release builds.
enum TestMode {
    /// Scans the bundled sample page instead of the camera.
    static let usesSamplePage = hasArgument("-uiTestSamplePage")
    /// Scans an empty image, which contains no text.
    static let usesBlankPage = hasArgument("-uiTestBlankPage")
    /// Behaves as if camera access was denied.
    static let cameraDenied = hasArgument("-uiTestCameraDenied")

    /// Uses the dark appearance, because changing the simulator's own has no effect on some versions.
    static let usesDarkMode = hasArgument("-uiTestDark")

    static let isActive = usesSamplePage || usesBlankPage || cameraDenied

    /// Tests keep their data apart, so running them never touches real snippets.
    static let snippetsFileName = isActive ? "snippets-uitest.json" : "snippets.json"

    static let defaults: UserDefaults = {
        let suiteName = "ClikCopyUITests"
        guard isActive, let suite = UserDefaults(suiteName: suiteName) else { return .standard }
        suite.removePersistentDomain(forName: suiteName)
        return suite
    }()

    static var scanImage: UIImage? {
        if usesSamplePage { return UIImage(named: "SampleText") }
        if usesBlankPage {
            let size = CGSize(width: 600, height: 300)
            return UIGraphicsImageRenderer(size: size).image { context in
                UIColor.white.setFill()
                context.fill(CGRect(origin: .zero, size: size))
            }
        }
        return nil
    }

    private static func hasArgument(_ name: String) -> Bool {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains(name)
        #else
        return false
        #endif
    }
}
