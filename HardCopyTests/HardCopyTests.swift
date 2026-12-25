//
//  HardCopyTests.swift
//  HardCopyTests
//
//  Created by rsingh on 3/26/25.
//

import Testing
import UIKit
@testable import ClikCopy

struct HardCopyTests {

    @Test func cleaningKeepsLinesAndDropsExtraSpace() {
        #expect(cleanRecognizedText("  one  \n\n\n two ") == "one\n\ntwo")
        #expect(cleanRecognizedText("   ").isEmpty)
    }

    /// WCAG AA asks for a contrast of at least 4.5:1 for body text.
    @Test(arguments: [UIUserInterfaceStyle.light, .dark])
    func textIsReadableOnEverySurface(style: UIUserInterfaceStyle) {
        for surface in [Theme.screenUIColor, Theme.cardUIColor] {
            for text in [UIColor.label, Theme.mutedTextUIColor, Theme.accentUIColor] {
                #expect(contrast(text, surface, style) >= 4.5)
            }
        }
    }

    private func contrast(_ first: UIColor, _ second: UIColor, _ style: UIUserInterfaceStyle) -> CGFloat {
        let traits = UITraitCollection(userInterfaceStyle: style)
        let values = [first, second].map { luminance($0.resolvedColor(with: traits)) }.sorted()
        return (values[1] + 0.05) / (values[0] + 0.05)
    }

    private func luminance(_ color: UIColor) -> CGFloat {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        let linear = [red, green, blue].map { $0 <= 0.03928 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]
    }
}
