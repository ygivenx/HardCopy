//
//  Theme.swift
//  HardCopy
//

import SwiftUI
import UIKit

/// Colors that follow the system's light and dark appearance.
/// Text on these surfaces uses the system label colors, which adapt too.
enum Theme {
    static let screenUIColor = adaptive(
        light: UIColor(red: 248/255, green: 250/255, blue: 252/255, alpha: 1),
        dark: .black
    )

    static let cardUIColor = adaptive(
        light: .white,
        dark: UIColor(red: 28/255, green: 28/255, blue: 30/255, alpha: 1)
    )

    static let mutedTextUIColor = adaptive(
        light: UIColor(red: 100/255, green: 116/255, blue: 139/255, alpha: 1),
        dark: UIColor(red: 148/255, green: 163/255, blue: 184/255, alpha: 1)
    )

    static let accentUIColor = adaptive(
        light: UIColor(red: 37/255, green: 99/255, blue: 235/255, alpha: 1),
        dark: UIColor(red: 96/255, green: 165/255, blue: 250/255, alpha: 1)
    )

    static let screen = Color(uiColor: screenUIColor)
    static let card = Color(uiColor: cardUIColor)
    static let mutedText = Color(uiColor: mutedTextUIColor)
    static let accent = Color(uiColor: accentUIColor)

    private static func adaptive(light: UIColor, dark: UIColor) -> UIColor {
        UIColor { $0.userInterfaceStyle == .dark ? dark : light }
    }
}
